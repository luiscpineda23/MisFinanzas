import SwiftData
import SwiftUI

/// Movimientos.dc.html (MOV-04 a MOV-08).
struct MovimientosView: View {
    @Query(sort: \Movimiento.fecha, order: .reverse) private var movimientos: [Movimiento]
    @Query private var ajustes: [Ajustes]
    /// nil = el mes financiero actual.
    @State private var vista: VistaMovimientos?
    @State private var filtro = Filtro.todos
    @State private var busqueda = ""
    @State private var selectorAbierto = false

    private let cal = Calendar.current
    private var dia: Int { ajustes.first?.diaInicio ?? 1 }
    private var habil: Bool { ajustes.first?.habilAnterior ?? false }
    private var moneda: String { ajustes.first?.monedaBase ?? "COP" }
    private var actual: PeriodoFinanciero.Periodo {
        PeriodoFinanciero.periodo(de: .now, diaInicio: dia, habilAnterior: habil, calendar: cal)
    }
    private var vistaActual: VistaMovimientos { vista ?? .periodo(actual.inicio) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Movimientos").fuente(26, .heavy)
                    Spacer()
                    Button { selectorAbierto = true } label: {
                        HStack(spacing: 6) {
                            Text(titulo).fuente(14, .bold)
                            Image(systemName: "chevron.down").fuente(12, .bold)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(Color.superficie, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(EstiloPresion())
                    .accessibilityHint("Elegir periodo")
                }
                switch vistaActual {
                case .ano(let a):
                    VistaAnualView(resumen: ResumenMovimientos.ano(movimientos, ano: a, diaInicio: dia, habilAnterior: habil, calendar: cal),
                                   actual: actual, moneda: moneda)
                case .periodo(let inicio):
                    contenidoPeriodo(PeriodoFinanciero.periodo(de: inicio, diaInicio: dia, habilAnterior: habil, calendar: cal))
                }
            }
            .foregroundStyle(Color.texto)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Color.fondo)
        .sheet(isPresented: $selectorAbierto) {
            SelectorPeriodoView(opcionesPeriodo: ResumenMovimientos.opcionesPeriodo(movimientos, diaInicio: dia, habilAnterior: habil, calendar: cal),
                                opcionesAno: ResumenMovimientos.opcionesAno(movimientos, diaInicio: dia, habilAnterior: habil, calendar: cal),
                                actual: actual,
                                seleccion: vistaActual, diaInicio: dia, moneda: moneda) { vista = $0 }
        }
    }

    private var titulo: String {
        switch vistaActual {
        case .ano(let a): "Año \(a)"
        case .periodo(let inicio):
            Fechas.rango(PeriodoFinanciero.periodo(de: inicio, diaInicio: dia, habilAnterior: habil, calendar: cal), calendar: cal)
        }
    }

    @ViewBuilder
    private func contenidoPeriodo(_ p: PeriodoFinanciero.Periodo) -> some View {
        let todos = ResumenMovimientos.filtrar(movimientos, en: p, filtro: .todos, busqueda: "", calendar: cal)
        let lista = ResumenMovimientos.filtrar(movimientos, en: p, filtro: filtro, busqueda: busqueda, calendar: cal)

        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.textoSecundario)
            TextField("Buscar movimiento", text: $busqueda).fuente(15, .medium)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 46)
        .background(Color.superficie, in: RoundedRectangle(cornerRadius: 14))

        HStack(spacing: 8) {
            ForEach(Filtro.allCases, id: \.self) { f in
                Chip(titulo: f.titulo, activo: filtro == f) { withAnimation(.snappy) { filtro = f } }
            }
        }

        GastosPorCategoria(categorias: ResumenMovimientos.gastosPorCategoria(todos), moneda: moneda)

        if lista.isEmpty {
            Text(todos.isEmpty ? "Aún no hay movimientos en este periodo. Toca + para agregar uno." : "Ningún movimiento coincide.")
                .fuente(14, .medium)
                .foregroundStyle(Color.textoSecundario)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
        }
        ForEach(ResumenMovimientos.agrupar(lista, calendar: cal), id: \.titulo) { g in
            VStack(alignment: .leading, spacing: 6) {
                Text(g.titulo).fuente(13, .bold).foregroundStyle(Color.textoSecundario).padding(.leading, 4)
                VStack(spacing: 0) {
                    ForEach(g.items) { m in
                        FilaMovimiento(m: m, moneda: moneda)
                        if m.id != g.items.last?.id { Divider().overlay(Color.superficieSuave) }
                    }
                }
                .padding(.horizontal, 14)
                .background(Color.superficie, in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }
}

/// Barra de las 3 categorías principales + Otros (Movimientos.dc.html).
private struct GastosPorCategoria: View {
    let categorias: [(categoria: String, total: Decimal)]
    let moneda: String

    var body: some View {
        let total = categorias.reduce(Decimal(0)) { $0 + $1.total }
        if total > 0 {
            let top = categorias.prefix(3).map { ($0.categoria, $0.total) }
            let otros = total - top.reduce(Decimal(0)) { $0 + $1.1 }
            let partes = top.enumerated().map { ($0.element.0, $0.element.1, paletaCategorias[$0.offset]) }
                + (otros > 0 ? [("Otros", otros, Color(hex: "CBD5E1"))] : [])
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Gastos por categoría").fuente(14, .bold)
                    Spacer()
                    Text(total.moneda(moneda)).fuente(13, .bold)
                }
                BarraApilada(partes: partes.map { (($0.1 / total).double, $0.2) })
                HStack {
                    ForEach(partes.indices, id: \.self) { i in
                        if i > 0 { Spacer(minLength: 4) }
                        Text("\(Text("●").foregroundStyle(partes[i].2)) \(partes[i].0) \(Int(((partes[i].1 / total).double * 100).rounded()))%")
                    }
                }
                .fuente(11, .semibold)
                .foregroundStyle(Color.textoSecundario)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .tarjeta(padding: 16)
        }
    }
}

#Preview {
    MovimientosView().modelContainer(Semilla.contenedorDePrueba())
}
