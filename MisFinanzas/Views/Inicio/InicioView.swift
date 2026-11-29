import SwiftData
import SwiftUI

/// Main.dc.html (INI-01 a INI-06).
struct InicioView: View {
    @Query(sort: \Movimiento.fecha, order: .reverse) private var movimientos: [Movimiento]
    @Query private var fijos: [Fijo]
    @Query private var deudas: [Deuda]
    @Query private var ajustes: [Ajustes]
    /// Cambia de pestaña (Ver todos, intereses).
    let irA: (Pestana) -> Void
    /// nil = el mes financiero actual.
    @State private var vista: VistaMovimientos?
    @State private var selectorAbierto = false
    @State private var enAjustes = false

    private let cal = Calendar.current
    private var a: Ajustes? { ajustes.first }
    private var dia: Int { a?.diaInicio ?? 1 }
    private var habil: Bool { a?.habilAnterior ?? false }
    private var moneda: String { a?.monedaBase ?? "COP" }
    private var actual: PeriodoFinanciero.Periodo {
        PeriodoFinanciero.periodo(de: .now, diaInicio: dia, habilAnterior: habil, calendar: cal)
    }
    private var vistaActual: VistaMovimientos { vista ?? .periodo(actual.inicio) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    encabezado
                    balance
                    proximosPagos
                    if deudas.contains(where: { $0.saldo > 0 }) { intereses }
                    if let m = movimientos.first {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Últimos movimientos").font(.system(size: 17, weight: .bold))
                            FilaMovimiento(m: m, moneda: moneda, conFecha: true)
                                .padding(.horizontal, 14).padding(.vertical, 2)
                                .background(Color.superficie, in: RoundedRectangle(cornerRadius: 20))
                                .onTapGesture { irA(.movimientos) }
                        }
                    }
                }
                .foregroundStyle(Color.texto)
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .background(Color.fondo)
            .espacioBarra()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $enAjustes) { AjustesView().espacioBarra() }
        }
        .sheet(isPresented: $selectorAbierto) {
            SelectorPeriodoView(opcionesPeriodo: ResumenMovimientos.opcionesPeriodo(movimientos, diaInicio: dia, habilAnterior: habil, calendar: cal),
                                opcionesAno: ResumenMovimientos.opcionesAno(movimientos, diaInicio: dia, habilAnterior: habil, calendar: cal),
                                actual: actual, seleccion: vistaActual, diaInicio: dia, moneda: moneda) { vista = $0 }
        }
    }

    /// INI-01 e INI-02.
    private var encabezado: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(a?.nombre.isEmpty == false ? "Hola, \(a!.nombre)" : "Hola")
                    .font(.system(size: 14)).foregroundStyle(Color.textoSecundario)
                Button { selectorAbierto = true } label: {
                    HStack(spacing: 6) {
                        Text(titulo).font(.system(size: 22, weight: .heavy))
                        Image(systemName: "chevron.down").font(.system(size: 14, weight: .bold))
                    }
                }
                .buttonStyle(EstiloPresion())
                .accessibilityHint("Elegir periodo")
            }
            Spacer()
            Button { enAjustes = true } label: {
                Text(a?.iniciales ?? "?").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.acentoTexto)
                    .frame(width: 44, height: 44)
                    .background(Color.acentoSuave, in: Circle())
            }
            .buttonStyle(EstiloPresion())
            .accessibilityLabel("Perfil y ajustes")
        }
    }

    private var titulo: String {
        switch vistaActual {
        case .ano(let n): "Año \(n)"
        case .periodo(let inicio):
            Fechas.rango(PeriodoFinanciero.periodo(de: inicio, diaInicio: dia, habilAnterior: habil, calendar: cal), calendar: cal)
        }
    }

    /// INI-03.
    private var balance: some View {
        let t: (ingresos: Decimal, gastos: Decimal)
        switch vistaActual {
        case .ano(let n):
            let r = ResumenMovimientos.ano(movimientos, ano: n, diaInicio: dia, habilAnterior: habil, calendar: cal)
            t = (r.ingresos, r.gastos)
        case .periodo(let inicio):
            let p = PeriodoFinanciero.periodo(de: inicio, diaInicio: dia, habilAnterior: habil, calendar: cal)
            t = ResumenMovimientos.totales(ResumenMovimientos.filtrar(movimientos, en: p, filtro: .todos, busqueda: "", calendar: cal))
        }
        let b = t.ingresos - t.gastos
        let esAno = if case .ano = vistaActual { true } else { false }
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(esAno ? "Balance del año" : "Balance del periodo")
                    .font(.system(size: 14, weight: .medium))
                Text(b < 0 ? b.monedaConSigno(moneda) : b.moneda(moneda)).font(.system(size: 36, weight: .heavy))
                    .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            }
            HStack(spacing: 10) {
                mini("↑ Ingresos", t.ingresos)
                mini("↓ Gastos", t.gastos)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.acento, in: RoundedRectangle(cornerRadius: 26))
        .shadow(color: Color.acento.opacity(0.45), radius: 20, y: 18)
    }

    private func mini(_ titulo: String, _ valor: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo).font(.system(size: 12, weight: .medium))
            Text(valor.moneda(moneda)).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
    }

    /// INI-04.
    private var proximosPagos: some View {
        let pagos = ResumenInicio.proximosPagos(fijos: fijos, deudas: deudas, periodo: actual, calendar: cal)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Próximos pagos").font(.system(size: 17, weight: .bold))
                Spacer()
                Button("Ver todos") { irA(.fijos) }.font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.acentoTexto)
            }
            if pagos.isEmpty {
                Text("No tienes pagos pendientes. Agrega tus gastos fijos en Fijos.")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(pagos.indices, id: \.self) { i in tarjetaPago(pagos[i]) }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.horizontal, -20)
            }
        }
    }

    private func tarjetaPago(_ p: ResumenInicio.Pago) -> some View {
        let faltan = cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: p.fecha).day ?? 0
        let pronto = faltan <= 3
        return Button { irA(p.esDeuda ? .deudas : .fijos) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(ResumenFijos.cuando(p.fecha, hoy: .now, calendar: cal))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(pronto ? Color.gasto : Color.textoSecundario)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(pronto ? Color.gastoFondo : Color.superficieSuave, in: Capsule())
                Text(p.nombre).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                Text(p.monto.moneda(moneda)).font(.system(size: 15, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(14)
            .frame(width: 132, alignment: .leading)
            .background(Color.superficie, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(EstiloPresion())
        .accessibilityElement(children: .combine)
    }

    /// INI-05: lo mismo que la tarjeta de Deudas (DEU-01).
    private var intereses: some View {
        let activas = deudas.filter { $0.saldo > 0 }
        let interes = activas.reduce(Decimal(0)) { $0 + $1.interesDelMes }
        let cuotas = activas.reduce(Decimal(0)) { $0 + $1.cuota }
        let fi = cuotas > 0 ? min(1, (interes / cuotas).double) : 0
        return Button { irA(.deudas) } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Intereses de tus deudas este mes").font(.system(size: 13, weight: .medium)).foregroundStyle(Color.textoSecundario)
                        Text(interes.moneda(moneda)).font(.system(size: 24, weight: .heavy))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.textoSecundario)
                }
                BarraApilada(partes: [(1 - fi, Color.acento), (fi, Color.gastoBarra)])
                HStack {
                    Text("Abono a capital \(ResumenDeudas.porcentaje(1 - fi, decimales: 0))").foregroundStyle(Color.textoSecundario)
                    Spacer()
                    Text("Intereses \(ResumenDeudas.porcentaje(fi, decimales: 0))").fontWeight(.bold).foregroundStyle(Color.gasto)
                }
                .font(.system(size: 12, weight: .medium))
            }
            .tarjeta(radio: 22, padding: 16)
        }
        .buttonStyle(EstiloPresion())
    }
}

#Preview {
    InicioView { _ in }.modelContainer(Semilla.contenedorDePrueba())
}
