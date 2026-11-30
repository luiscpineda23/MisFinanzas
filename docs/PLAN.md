# Plan — MisFinanzas

Meta: que la app haga todo lo que describe el [`README.md`](../README.md). Los requisitos y sus criterios de aceptación están en [`REQUISITOS.md`](REQUISITOS.md); cada tarea cita sus IDs.

Reglas:
- Cada fase termina con la app compilando, las pruebas en verde y la pantalla verificada en el simulador (claro y oscuro) contra su `.dc.html`.
- La lógica va en `Calculators/` y se prueba **antes** que la vista.
- Verificación: `xcodebuild -scheme MisFinanzas -destination 'platform=iOS Simulator,name=iPhone 17' build test`.

---

## Fase 0 — Base del proyecto
- [x] Deployment target iOS 17.0 y Swift 6 en el target (GEN-01); solo iPhone, orientación vertical
- [x] Quitar `import Playgrounds` / `#Playground` de `ContentView.swift`
- [x] Target de pruebas `MisFinanzasTests` (GEN-08)
- [x] Carpetas `App/` y `Utilities/`; las demás (`Models/`, `Views/…`, `Calculators/`…) se crean con su primer archivo, porque git no guarda carpetas vacías
- [x] Color Sets claro/oscuro para cada token de DISENO §1 (GEN-05)
- [x] Formato de moneda con `FormatStyle.currency` y locale `es_CO` (GEN-03, GEN-04)

## Fase 1 — Lógica pura (`Calculators/`), con pruebas primero
- [x] `Interes`: tasa mensual EA/MV, interés del mes, meses restantes (`nil` si la cuota no cubre el interés) (CALC-01 a CALC-03, DEU-06). El abono a capital (`cuota − interés`) y la fecha final (`Calendar.date(byAdding: .month…)`) se calculan donde se usan.
- [x] `PlanDePago`: traducción de `simulate()`; las pruebas comparan con el JS del diseño (CALC-04)
- [x] `FestivosColombia` + `PeriodoFinanciero`: periodo de una fecha, periodos anteriores, día hábil anterior (PER-02 a PER-04). Incluye la Virgen de Chiquinquirá (Ley 2578 de 2026): 19 festivos en 2026. El año es el año calendario, así que no necesita función propia.
- [x] `Frecuencia`: pagos al año, mensualizado, % de ingresos, próxima fecha (CALC-05, FIJ-08, FIJ-10). La frecuencia anual guarda `[día, mes]`.

## Fase 2 — Modelos y estructura de la app
- [x] Modelos SwiftData: `Movimiento`, `Fijo`, `PagoFijo`, `Deuda`, `TipoDeuda`, `Ajustes` (GEN-02, FIJ-05). Montos en `Decimal`; `Decimal.double` para los cálculos.
- [x] Datos iniciales: tipos de deuda predeterminados y `Ajustes` único (DEU-08), cargados antes del primer frame
- [x] `TabView` con la barra del sistema oculta, barra propia con el `+` central (GEN-06); pestañas provisionales
- [x] Bloqueo con Face ID y alternativa del código (SEG-01 a SEG-03); se vuelve a bloquear al pasar a segundo plano. Apariencia claro/oscuro/automática aplicada desde `Ajustes` (AJU-04).

## Fase 3 — Movimientos
- [x] Componentes: tarjeta, fila de lista, chip, selector segmentado, hoja inferior, teclado numérico (UX-01)
- [x] Hoja Nuevo movimiento (MOV-01 a MOV-03)
- [x] Lista agrupada, filtros y buscador (MOV-04, MOV-05)
- [x] Hoja de periodo y gastos por categoría (MOV-06, MOV-08)
- [x] Vista anual con Swift Charts (MOV-07)

Notas: la lógica vive en `ViewModels/TransactionSummary.swift`, `Calculators/Keypad.swift` y `Utilities/DateText.swift`, con pruebas en `TransactionsTests`. El target `MisFinanzasUITests` recorre las pantallas con datos de ejemplo (argumento de lanzamiento `-sample`, solo en DEBUG) y guarda capturas en el `.xcresult`.

## Fase 4 — Fijos
- [x] Pantalla Fijos: selector, resúmenes, lista con ✓ por periodo y campana (FIJ-01 a FIJ-05)
- [x] Hoja Nuevo fijo con frecuencias y resumen (FIJ-06 a FIJ-08, FIJ-10)
- [x] `Services/Notificaciones`: programar, actualizar y cancelar (FIJ-09)

Notas: los totales usan el monto mensualizado (un quincenal de 100.000 pesa 200.000 al mes). La misma hoja sirve para editar y eliminar (se abre al tocar la fila). Los avisos se recalculan todos juntos (`Notificaciones.sincronizar`) al guardar, borrar, marcar ✓, cambiar la campana y al volver a la app: 2 por fijo, a las 9:00, y se omiten los de pagos ya marcados en el periodo actual.

## Fase 5 — Deudas
- [x] Pantalla Deudas: tarjeta de intereses, estrategia, lista ordenada (DEU-01 a DEU-03, DEU-13)
- [x] Hoja Nueva deuda con vista previa y selector de tipo (DEU-04 a DEU-09)
- [x] Detalle de deuda y Registrar pago (DEU-10, DEU-11)
- [x] Plan de pago con abono extra (DEU-12)

Notas: la estrategia (Avalancha/Bola de nieve) se comparte entre la lista y el plan y se recuerda (`@AppStorage`). "Registrar pago" pide confirmación y baja el saldo en cuota − interés del mes; no crea un movimiento. La misma hoja sirve para editar y eliminar; si el saldo editado supera el monto inicial, el monto inicial sube. Los recordatorios de cuotas (3 días antes) van en `Notificaciones.sincronizar` junto con los de fijos. Cada pantalla apilada en un NavigationStack reserva el alto de la barra de pestañas con `espacioBarra()`.

## Fase 6 — Inicio
- [x] Saludo, periodo, avatar (INI-01, INI-02)
- [x] Balance, próximos pagos, intereses del mes, último movimiento (INI-03 a INI-06)

Notas: el periodo de Inicio usa el mismo selector de Movimientos (mes financiero o año) y cambia el balance. Próximos pagos junta gastos fijos y cuotas; se ocultan los fijos marcados en el periodo y las cuotas con "Registrar pago" en el periodo (`Deuda.ultimoPago`). El avatar abre `AjustesView`, provisional hasta la Fase 7.

## Fase 7 — Ajustes
- [x] Nombre, mes financiero, Face ID, apariencia, notificaciones, tipos de deuda (AJU-01 a AJU-07, PER-01, PER-05)

Notas: Face ID solo se activa si el iPhone puede autenticar (biometría o código). Al activar notificaciones se pide permiso; si el usuario lo niega, el interruptor vuelve a apagado con un aviso. Cambiar el día de inicio o el día hábil reprograma los recordatorios. La moneda es de solo lectura hasta la Fase 8. Tipos de deuda: lista con uso; se pueden borrar los que no tienen deudas.

## Fase 8 — Multimoneda
- [x] Moneda base en Ajustes (MON-01, AJU-05)
- [x] `Services/TasasDeCambio` + caché, probado con un `URLProtocol` falso (MON-03, MON-04)
- [x] Moneda opcional en Nuevo movimiento, con la conversión guardada al momento de guardar (MON-02)

Notas: monedas COP, USD, EUR, MXN y GBP. La caché (Caches/tasas.json) se usa sin consultar si tiene menos de 12 h; sin conexión se usa la que haya, de la misma base. Sin tasas, la hoja vuelve a la moneda base con un aviso. Cambiar la moneda base no convierte lo ya guardado (se avisa). El teclado solo admite enteros, también en USD/EUR.

## Fase 9 — Pulido y documentación
- [x] Animaciones y Reducir movimiento (UX-02, UX-03)
- [x] Accesibilidad: etiquetas, Dynamic Type (UX-04 a UX-06)
- [x] Capturas en `docs/screenshots/` (`inicio`, `fijos`, `deudas`, `plan`)
- [x] README: requisitos de Xcode, iOS y Swift; MV como tasa mensual; regla del día hábil anterior; red solo para tasas; usuario de GitHub y perfil de Workana
- [x] Diseños: enlaces `*Oscuro.dc.html` rotos en `docs/disenos/oscuro/`

Notas: los textos usan `.fuente(tamaño, peso)` (`@ScaledMetric`), que respeta Dynamic Type hasta XXXL; los tamaños de accesibilidad se limitan a XXXL. Con Reducir movimiento: entrada solo con fundido, sin escala al presionar, y el segmentado, el ✓ y el reordenamiento cambian sin animar.

## Fase 10 — Idiomas
- [x] Idioma en Ajustes, junto a la moneda: español o inglés (AJU-08)
- [x] Todos los textos en `Localizable.xcstrings` (español como base) y el permiso de Face ID en `InfoPlist.xcstrings`

Notas: las claves son semánticas, en mayúsculas (`HI_USER` → "Hola, %@" / "Hi, %@"), y el código usa los símbolos que Xcode genera del catálogo (`Text(.hiUser(name))`, `String(.today, locale:)`); para un texto nuevo se agrega la clave al catálogo con su valor en español e inglés y luego se usa su símbolo. Ningún texto visible va como literal en el código (los símbolos y números van con `Text(verbatim:)`). El idioma se aplica con `.environment(\.locale)` en la raíz, así que cambia sin reiniciar. Lo que se arma como `String` (fechas, "En 3 días", avisos, notificaciones) recibe el `locale` y usa `String(_:locale:)`. Las categorías y los tipos de deuda predeterminados se siguen guardando en español y se traducen al mostrarlos; la búsqueda acepta los dos nombres. Los montos mantienen el formato es_CO ($ 2.450.000) en los dos idiomas. `AppSettings.language` es opcional porque SwiftData no rellena un enum nuevo en bases existentes (nil = español).

Nota: el código (tipos, propiedades, funciones, variables, ids de notificación y claves de `@AppStorage`) está en inglés; los comentarios y la documentación siguen en español. Los datos visibles guardados (categorías, tipos de deuda predeterminados) siguen en español y se traducen al mostrarlos. Al renombrar los modelos de SwiftData la app usa un store nuevo (`MisFinanzas.store`), así que empieza sin datos.
