import XCTest
@testable import MisFinanzas

/// Responde sin red: un JSON fijo o un error de conexión.
final class ProtocoloFalso: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var datos: Data?
    nonisolated(unsafe) static var pedidas: [URL] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.pedidas.append(request.url!)
        guard let d = Self.datos else {
            return client!.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        }
        client!.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                            cacheStoragePolicy: .notAllowed)
        client!.urlProtocol(self, didLoad: d)
        client!.urlProtocolDidFinishLoading(self)
    }
}

final class TasasDeCambioTests: XCTestCase {
    private var sesion: URLSession!
    private var cache: URL!
    private let ahora = Date(timeIntervalSince1970: 1_795_900_000)

    override func setUp() {
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [ProtocoloFalso.self]
        sesion = URLSession(configuration: c)
        cache = FileManager.default.temporaryDirectory.appending(path: "tasas-\(UUID()).json")
        ProtocoloFalso.pedidas = []
        ProtocoloFalso.datos = Data("""
        {"result":"success","base_code":"COP","time_last_update_unix":1795824000,"rates":{"COP":1,"USD":0.00025,"EUR":0.0002}}
        """.utf8)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: cache) }

    func testDescargaSoloConLaMonedaBase() async throws {
        let r = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        let t = try XCTUnwrap(r)
        XCTAssertEqual(ProtocoloFalso.pedidas.map(\.absoluteString), ["https://open.er-api.com/v6/latest/COP"])
        XCTAssertEqual(t.tasa("USD"), 4000)
        XCTAssertEqual(t.tasa("EUR"), 5000)
        XCTAssertNil(t.tasa("JPY"))
        XCTAssertEqual(t.fecha, Date(timeIntervalSince1970: 1_795_824_000))
        XCTAssertTrue(FileManager.default.fileExists(atPath: cache.path()))
    }

    func testCacheRecienteNoConsulta() async {
        _ = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        let t = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora + 3600)
        XCTAssertEqual(ProtocoloFalso.pedidas.count, 1)
        XCTAssertEqual(t?.tasa("USD"), 4000)
    }

    // MON-04: en modo avión con caché se sigue pudiendo convertir.
    func testSinConexionUsaLaCacheVieja() async {
        _ = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        ProtocoloFalso.datos = nil
        let t = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora + 2 * 86400)
        XCTAssertEqual(ProtocoloFalso.pedidas.count, 2)
        XCTAssertEqual(t?.tasa("USD"), 4000)
        XCTAssertEqual(t?.consultada, ahora)
    }

    func testSinConexionNiCacheNoHayTasas() async {
        ProtocoloFalso.datos = nil
        let t = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        XCTAssertNil(t)
    }

    func testCacheDeOtraBaseNoSirve() async {
        _ = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        ProtocoloFalso.datos = nil
        let t = await TasasDeCambio.obtener(base: "USD", sesion: sesion, cache: cache, ahora: ahora)
        XCTAssertNil(t)
    }

    func testRespuestaDeErrorNoSeGuarda() async {
        ProtocoloFalso.datos = Data(#"{"result":"error","error-type":"unsupported-code"}"#.utf8)
        let t = await TasasDeCambio.obtener(base: "COP", sesion: sesion, cache: cache, ahora: ahora)
        XCTAssertNil(t)
        XCTAssertFalse(FileManager.default.fileExists(atPath: cache.path()))
    }

    func testConversion() {
        XCTAssertEqual(TasasDeCambio.convertir(50, tasa: 4000), 200_000)
        XCTAssertEqual(TasasDeCambio.convertir(3, tasa: Decimal(string: "0.000257")!), Decimal(string: "0")!)
        XCTAssertEqual(TasasDeCambio.convertir(1000, tasa: Decimal(string: "0.000257")!), Decimal(string: "0.26")!)
    }
}
