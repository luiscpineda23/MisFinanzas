import XCTest
@testable import MisFinanzas

/// Responde sin red: un JSON fijo o un error de conexión.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var responseData: Data?
    nonisolated(unsafe) static var requestedURLs: [URL] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.requestedURLs.append(request.url!)
        guard let data = Self.responseData else {
            return client!.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        }
        client!.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                            cacheStoragePolicy: .notAllowed)
        client!.urlProtocol(self, didLoad: data)
        client!.urlProtocolDidFinishLoading(self)
    }
}

final class ExchangeRatesTests: XCTestCase {
    private var session: URLSession!
    private var cache: URL!
    private let now = Date(timeIntervalSince1970: 1_795_900_000)

    override func setUp() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        session = URLSession(configuration: configuration)
        cache = FileManager.default.temporaryDirectory.appending(path: "rates-\(UUID()).json")
        StubURLProtocol.requestedURLs = []
        StubURLProtocol.responseData = Data("""
        {"result":"success","base_code":"COP","time_last_update_unix":1795824000,"rates":{"COP":1,"USD":0.00025,"EUR":0.0002}}
        """.utf8)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: cache) }

    func testDownloadsWithBaseCurrencyOnly() async throws {
        let result = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        let rates = try XCTUnwrap(result)
        XCTAssertEqual(StubURLProtocol.requestedURLs.map(\.absoluteString), ["https://open.er-api.com/v6/latest/COP"])
        XCTAssertEqual(rates.rate("USD"), 4000)
        XCTAssertEqual(rates.rate("EUR"), 5000)
        XCTAssertNil(rates.rate("JPY"))
        XCTAssertEqual(rates.date, Date(timeIntervalSince1970: 1_795_824_000))
        XCTAssertTrue(FileManager.default.fileExists(atPath: cache.path()))
    }

    func testRecentCacheSkipsRequest() async {
        _ = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        let rates = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now + 3600)
        XCTAssertEqual(StubURLProtocol.requestedURLs.count, 1)
        XCTAssertEqual(rates?.rate("USD"), 4000)
    }

    // MON-04: en modo avión con caché se sigue pudiendo convertir.
    func testOfflineUsesStaleCache() async {
        _ = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        StubURLProtocol.responseData = nil
        let rates = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now + 2 * 86400)
        XCTAssertEqual(StubURLProtocol.requestedURLs.count, 2)
        XCTAssertEqual(rates?.rate("USD"), 4000)
        XCTAssertEqual(rates?.fetchedAt, now)
    }

    func testOfflineWithoutCacheHasNoRates() async {
        StubURLProtocol.responseData = nil
        let rates = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        XCTAssertNil(rates)
    }

    func testCacheForOtherBaseIsIgnored() async {
        _ = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        StubURLProtocol.responseData = nil
        let rates = await ExchangeRates.load(base: "USD", session: session, cache: cache, now: now)
        XCTAssertNil(rates)
    }

    func testErrorResponseIsNotSaved() async {
        StubURLProtocol.responseData = Data(#"{"result":"error","error-type":"unsupported-code"}"#.utf8)
        let rates = await ExchangeRates.load(base: "COP", session: session, cache: cache, now: now)
        XCTAssertNil(rates)
        XCTAssertFalse(FileManager.default.fileExists(atPath: cache.path()))
    }

    func testConversion() {
        XCTAssertEqual(ExchangeRates.convert(50, rate: 4000), 200_000)
        XCTAssertEqual(ExchangeRates.convert(3, rate: Decimal(string: "0.000257")!), Decimal(string: "0")!)
        XCTAssertEqual(ExchangeRates.convert(1000, rate: Decimal(string: "0.000257")!), Decimal(string: "0.26")!)
    }
}
