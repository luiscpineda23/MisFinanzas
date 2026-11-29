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
- Face ID, apariencia (claro / oscuro / automático), moneda, notificaciones y tipos de deuda.

### 🔒 Seguridad
- Bloqueo con Face ID / Touch ID (LocalAuthentication).
- Datos guardados solo en el dispositivo con SwiftData.

## 🧮 Cálculos clave

```swift
// Tasa efectiva anual → tasa mensual (si el usuario ingresa MV, se usa directa)
let tasaMensual = pow(1 + tasaEA, 1.0 / 12.0) - 1

// Interés del mes y abono a capital
let interesDelMes = saldo * tasaMensual
let abonoACapital = cuota - interesDelMes

// Meses para terminar (cuota fija)
let meses = ceil(-log(1 - tasaMensual * saldo / cuota) / log(1 + tasaMensual))
```

**Plan de pago:** cada mes se causan intereses en todas las deudas, se pagan las cuotas mínimas y el dinero restante (abono extra + cuotas liberadas de deudas ya terminadas) se aplica a la deuda prioritaria según la estrategia.

**Mes financiero:** un movimiento con fecha `f` pertenece al periodo que inicia en el último día `diaInicio` ≤ `f`.

> ⚠️ Los cálculos son aproximados y con fines informativos; no reemplazan el extracto oficial de cada entidad.

## 🛠️ Tecnologías

| Área | Herramienta |
|---|---|
| Lenguaje | Swift 6 |
| UI | SwiftUI |
| Arquitectura | MVVM |
| Persistencia | SwiftData |
| Red | URLSession + async/await |
| Gráficas | Swift Charts |
| Notificaciones | UserNotifications (locales) |
| Seguridad | LocalAuthentication (Face ID) |
| Pruebas | XCTest |

## 🏗️ Arquitectura

```
MisFinanzas/
├── App/                   # Punto de entrada, bloqueo con Face ID
├── Models/                # Movimiento, Fijo, Deuda, TipoDeuda, Ajustes (SwiftData)
├── ViewModels/            # Lógica de presentación por módulo
├── Views/
│   ├── Inicio/
│   ├── Movimientos/
│   ├── Fijos/
│   ├── Deudas/            # Lista, detalle, nueva deuda, plan de pago
│   ├── Ajustes/
│   └── Componentes/       # Tarjetas, selector segmentado, hoja inferior, teclado
├── Services/              # Notificaciones, Face ID, tasas de cambio
├── Calculators/           # Intereses, proyecciones, plan de pago, periodos (lógica pura)
└── Utilities/             # Formato de moneda COP, fechas, extensiones
MisFinanzasTests/          # Pruebas unitarias
docs/
├── DISENO.md              # Guía de diseño (colores, tipografía, pantallas, animaciones)
└── disenos/               # Fuente HTML de cada pantalla (claro y oscuro)
```

## 🚀 Cómo ejecutar

**Requisitos:** Xcode 16 o superior, iOS 17 o superior.

```bash
git clone https://github.com/[TU-USUARIO]/MisFinanzas.git
cd MisFinanzas
open MisFinanzas.xcodeproj
```

## 🧪 Pruebas

Ejecuta con **⌘U**. Cubren: conversión EA → mensual, intereses y meses restantes, plan avalancha / bola de nieve con abono extra, cálculo de periodos financieros y totales de fijos.

## 🗺️ Próximas mejoras

- [ ] Administrador de tipos de deuda (renombrar, ocultar, unir).
- [ ] Presupuestos por categoría con alertas.
- [ ] Exportar a CSV.
- [ ] Widget con el próximo pago (WidgetKit).
- [ ] Sincronización con iCloud.

## 👤 Autor

**Luis Carlos Pineda H.** — Desarrollador iOS Senior

- LinkedIn: [luis-carlos-pineda-h](https://www.linkedin.com/in/luis-carlos-pineda-h-a10824192/)
- Workana: [ENLACE A TU PERFIL]
