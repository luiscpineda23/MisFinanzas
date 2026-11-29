import Charts
import SwiftUI

/// Vista "Año" de Movimientos.dc.html (MOV-07).
struct VistaAnualView: View {
    let resumen: ResumenMovimientos.Ano
    let actual: PeriodoFinanciero.Periodo
    let moneda: String

    var body: some View {
        VStack(spacing: 14) {
            tarjetaAhorro
            gastosPorPeriodo
            if !resumen.categorias.isEmpty { categorias }
        }
    }

    private var tarjetaAhorro: some View {
        let tasa = resumen.ingresos > 0 ? Int(((resumen.ahorro / resumen.ingresos).double * 100).rounded()) : 0
        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ahorro del año · \(tasa)% de tus ingresos").font(.system(size: 13, weight: .medium))
                Text(resumen.ahorro.moneda(moneda)).font(.system(size: 30, weight: .heavy))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            HStack(spacing: 10) {
                mini("↑ Ingresos", resumen.ingresos)
                mini("↓ Gastos", resumen.gastos)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.acento, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.acento.opacity(0.45), radius: 20, y: 18)
    }

    private func mini(_ titulo: String, _ valor: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titulo).font(.system(size: 12, weight: .medium))
            Text(valor.moneda(moneda)).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
    }

    private var gastosPorPeriodo: some View {
        // Etiqueta única por barra (ene…dic): las iniciales se repiten (M, J, A) y fusionarían barras.
        let barras = resumen.periodos.map { (mes: Fechas.meses[Calendar.current.component(.month, from: $0.periodo.inicio) - 1],
                                             gastos: $0.gastos.double, actual: $0.periodo == actual) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Gastos por periodo").font(.system(size: 14, weight: .bold))
                Spacer()
                Text("Promedio \((resumen.gastos / 12).moneda(moneda))/mes")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Color.textoSecundario)
            }
            Chart(barras, id: \.mes) { b in
                BarMark(x: .value("Periodo", b.mes), y: .value("Gastos", b.gastos))
                    .foregroundStyle(b.actual ? Color.acento.opacity(0.45) : Color.acento)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: 6))
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks { v in
                    AxisValueLabel {
                        Text((v.as(String.self) ?? "").prefix(1).uppercased()).font(.system(size: 10, weight: .bold))
                    }
                }
            }
            .frame(height: 70)
            .accessibilityLabel("Gastos por periodo del año")
        }
        .tarjeta()
    }

    private var categorias: some View {
        let maximo = resumen.categorias.first?.total ?? 1
        return VStack(alignment: .leading, spacing: 0) {
            Text("Gastos del año por categoría").font(.system(size: 14, weight: .bold)).padding(.vertical, 4)
            ForEach(resumen.categorias.indices, id: \.self) { i in
                let c = resumen.categorias[i]
                VStack(spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(c.categoria).font(.system(size: 13, weight: .semibold))
                        Spacer()
                        Text("\(Int(((c.total / resumen.gastos).double * 100).rounded()))%")
                            .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.textoSecundario)
                        Text(c.total.moneda(moneda)).font(.system(size: 13, weight: .bold)).frame(minWidth: 92, alignment: .trailing)
                    }
                    BarraApilada(partes: [((c.total / maximo).double, paletaCategorias[min(i, paletaCategorias.count - 1)]),
                                          (1 - (c.total / maximo).double, Color.superficieSuave)], alto: 6)
                }
                .padding(.vertical, 5)
            }
        }
        .tarjeta(padding: 16)
    }
}
