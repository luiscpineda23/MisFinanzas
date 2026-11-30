# 💰 MisFinanzas

App iOS para controlar tus finanzas personales: movimientos, **gastos e ingresos fijos con recordatorios**, **análisis de deudas** con los intereses que pagas cada mes, un **plan de pago** (avalancha o bola de nieve) y un **mes financiero configurable** (por ejemplo, del 20 al 19).

Proyecto de portafolio construido con **Swift**, **SwiftUI** y arquitectura **MVVM**.

> 🎨 Diseño: ver [`docs/DISENO.md`](docs/DISENO.md) y las pantallas en [`docs/disenos/`](docs/disenos/).

<p align="center">
  <img src="docs/screenshots/inicio.png" width="200" alt="Inicio">
  <img src="docs/screenshots/fijos.png" width="200" alt="Gastos e ingresos fijos">
  <img src="docs/screenshots/deudas.png" width="200" alt="Deudas">
  <img src="docs/screenshots/plan.png" width="200" alt="Plan de pago">
</p>

---

## ✨ Funcionalidades

### 📒 Movimientos
- Registro de ingresos y gastos con monto, categoría, fecha y nota (teclado numérico propio).
- Filtros Todos / Gastos / Ingresos y buscador.
- Selector de periodo: **mes financiero** (los últimos periodos) o **año**.
- **Vista anual:** ahorro del año, gastos por periodo y gastos del año por categoría.

### 📅 Fijos (gastos e ingresos)
- Pagos e ingresos recurrentes: mensual, quincenal (dos días), semanal o anual.
- **Notificaciones locales** configurables (de 1 a 10 días antes).
- Marcar como *pagado* / *recibido*.
- Porcentaje de los ingresos fijos comprometido en gastos fijos; costo anual de cada fijo.

### 💳 Deudas
- Registro con **tipo** (selector en lista con buscador y opción de crear tipos), nombre, saldo, cuota, tasa (**EA o MV**) y día de pago.
- Vista previa en vivo: interés del mes, abono a capital y fecha estimada de pago final; aviso si la cuota no cubre los intereses.
- **Intereses pagados por mes**, por deuda y en total.
- Detalle de cada deuda: progreso, reparto de la próxima cuota y saldo proyectado.
- **Plan de pago:** avalancha (mayor tasa primero) o bola de nieve (menor saldo primero), con simulación de **abono extra mensual** y reasignación de cuotas al terminar cada deuda.

### ⚙️ Ajustes
- Nombre con el que la app te saluda.
- **Mes financiero:** día de inicio (1–28) y opción de usar el día hábil anterior si cae en fin de semana o festivo.
- Face ID, apariencia (claro / oscuro / automático), moneda base, **idioma (español / inglés)**, notificaciones y tipos de deuda.

### 💱 Multimoneda
- Moneda base elegible (COP, USD, EUR, MXN o GBP); todo el formato la usa.
- Un movimiento se puede registrar en otra moneda: se convierte a la base **al guardar** y se guardan el monto original, la moneda y la tasa usada, así los totales no cambian cuando cambian las tasas.
- Tasas de [ExchangeRate-API](https://www.exchangerate-api.com) (`open.er-api.com`, sin API key), con caché en el dispositivo para usarlas sin conexión.

### 🔒 Seguridad y privacidad
- Bloqueo con Face ID / Touch ID (LocalAuthentication).
- Datos guardados solo en el dispositivo con SwiftData.
- La única llamada de red es la consulta de tasas de cambio, y solo envía el código de la moneda base. Ningún dato tuyo sale del teléfono.

## 🧮 Cálculos clave

```swift
// Tasa efectiva anual → tasa mensual
let monthlyRate = pow(1 + annualRate, 1.0 / 12.0) - 1
// MV (mes vencido) ya es una tasa mensual: se usa directa
let monthlyRate = mvRate

// Interés del mes y abono a capital
let monthlyInterest = balance * monthlyRate
let towardPrincipal = installment - monthlyInterest

// Meses para terminar (cuota fija)
let months = ceil(-log(1 - monthlyRate * balance / installment) / log(1 + monthlyRate))
```

**Plan de pago:** cada mes se causan intereses en todas las deudas, se pagan las cuotas mínimas y el dinero restante (abono extra + cuotas liberadas de deudas ya terminadas) se aplica a la deuda prioritaria según la estrategia.

**Mes financiero:** un movimiento con fecha `date` pertenece al periodo que inicia en el último día `startDay` ≤ `date` y termina el día anterior al siguiente inicio. Con la opción de día hábil anterior, si el inicio cae en sábado, domingo o **festivo de Colombia** (fijos, trasladados al lunes por la Ley Emiliani y los que dependen de la Pascua), el periodo empieza el día hábil anterior. Ejemplo: el 20 de diciembre de 2026 es domingo, así que el periodo empieza el viernes 18.

**Préstamo sin intereses:** con tasa 0, los meses restantes son `ceil(saldo / cuota)`.

> ⚠️ Los cálculos son aproximados y con fines informativos; no reemplazan el extracto oficial de cada entidad.

## 🛠️ Tecnologías

| Área | Herramienta |
|---|---|
| Lenguaje | Swift 6 |
| UI | SwiftUI |
| Arquitectura | MVVM |
| Persistencia | SwiftData |
| Red | URLSession + async/await (solo tasas de cambio) |
| Gráficas | Swift Charts |
| Notificaciones | UserNotifications (locales) |
| Seguridad | LocalAuthentication (Face ID) |
| Pruebas | XCTest y XCUITest |

## 🏗️ Arquitectura

```
MisFinanzas/
├── App/                   # Punto de entrada, pestañas, bloqueo con Face ID
├── Models/                # Transaction, FixedItem, Debt, DebtType, AppSettings (SwiftData)
├── ViewModels/            # Lógica de presentación por módulo
├── Views/
│   ├── Home/
│   ├── Transactions/
│   ├── FixedItems/
│   ├── Debts/             # Lista, detalle, nueva deuda, plan de pago
│   ├── Settings/
│   └── Components/        # Tarjetas, selector segmentado, hoja inferior, teclado
├── Services/              # Notificaciones locales, tasas de cambio
├── Calculators/           # Intereses, proyecciones, plan de pago, periodos (lógica pura)
├── Utilities/             # Formato de moneda COP, fechas, idioma, extensiones
└── Localizable.xcstrings  # Textos en español (base) e inglés
MisFinanzasTests/          # Pruebas unitarias
MisFinanzasUITests/        # Recorridos de UI que generan capturas
docs/
├── DISENO.md              # Guía de diseño (colores, tipografía, pantallas, animaciones)
├── REQUISITOS.md          # Requisitos numerados con criterio de aceptación
├── PLAN.md                # Plan por fases con notas de decisiones
└── disenos/               # Fuente HTML de cada pantalla (claro y oscuro)
```

## 🚀 Cómo ejecutar

**Requisitos:** Xcode 27 o superior (el proyecto usa su formato), iOS 17 o superior, Swift 6.

```bash
git clone https://github.com/luiscpineda23/MisFinanzas.git
cd MisFinanzas
open MisFinanzas.xcodeproj
```

Para ver la app con datos de ejemplo (solo en Debug, en memoria), activa el argumento de arranque `-sample` en *Product → Scheme → Edit Scheme → Run → Arguments*.

## 🧪 Pruebas

Ejecuta con **⌘U**.

- **Unitarias:** conversión EA / MV → mensual, intereses y meses restantes, plan avalancha / bola de nieve con abono extra (comparado con el JS de los diseños), periodos financieros y festivos de Colombia, fijos y recordatorios, próximos pagos, formato de moneda y tasas de cambio con un `URLProtocol` falso (caché y sin conexión).
- **UI:** recorren cada pantalla con los datos de ejemplo y guardan capturas en el `.xcresult`. La prueba en dólares consulta la API real, así que necesita conexión.

## 🗺️ Próximas mejoras

- [ ] Administrador de tipos de deuda (renombrar, ocultar, unir).
- [ ] Presupuestos por categoría con alertas.
- [ ] Exportar a CSV.
- [ ] Widget con el próximo pago (WidgetKit).
- [ ] Sincronización con iCloud.

## 👤 Autor

**Luis Carlos Pineda H.** — Desarrollador iOS Senior

- GitHub: [luiscpineda23](https://github.com/luiscpineda23)
- LinkedIn: [luis-carlos-pineda-h](https://www.linkedin.com/in/luis-carlos-pineda-h-a10824192/)
- Workana: [Perfil](https://www.workana.com/freelancer/96a5ee3e44e8aae5c5c34a3944f86893)
