# Requisitos — MisFinanzas

Requisitos extraídos del [`README.md`](../README.md), la [guía de diseño](DISENO.md) y la lógica de las pantallas en [`disenos/claro/`](disenos/claro/) (bloque `data-dc-script` de cada `.dc.html`). Cuando el README y un diseño difieren, **manda el diseño**, porque tiene la lógica exacta.

Cada requisito tiene un ID, su fuente y un criterio de aceptación (**CA**). El avance se sigue en [`PLAN.md`](PLAN.md).

**Fuentes:** `R` = README · `D` = DISENO.md · `P:<Pantalla>` = `disenos/claro/<Pantalla>.dc.html`

---

## GEN — Generales

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| GEN-01 | App iOS en Swift 6 + SwiftUI, arquitectura MVVM, **iOS 17+**. | R | El proyecto compila con deployment target 17.0 y modo de lenguaje Swift 6. |
| GEN-02 | Persistencia local con SwiftData; ningún dato del usuario sale del dispositivo. | R | No hay llamadas de red, salvo para consultar tasas de cambio (MON-03). |
| GEN-03 | Montos con formato de la moneda base; para COP `$ 2.450.000` (`es_CO`, sin decimales). | D §1 | `1234567` en COP se muestra como `$ 1.234.567`. |
| GEN-04 | Ingresos siempre en verde y con `+`; gastos con `−`. | D §1 | Las filas de ingreso usan el token `ingreso` y el prefijo `+`. |
| GEN-05 | Tema claro y oscuro con los tokens de la tabla de colores. | D §1 | Cada token es un Color Set con variante clara y oscura. |
| GEN-06 | Navegación por 5 pestañas: Inicio · Movimientos · `+` (botón elevado de 60 pt) · Fijos · Deudas. | D §3, P:Main | El `+` abre Nuevo movimiento; el `+` de cada sección abre su propia hoja. |
| GEN-07 | Áreas táctiles de al menos 44 pt. | D §1 | Todos los botones miden 44×44 o más. |
| GEN-08 | Pruebas unitarias con XCTest de toda la lógica de `Calculators/`. | R | `⌘U` pasa en verde. |

## SEG — Seguridad (Face ID)

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| SEG-01 | Bloqueo con Face ID / Touch ID (`LocalAuthentication`) al abrir la app, si está activado en Ajustes. | R, P:FaceID | Con Face ID activo, la app no muestra datos hasta autenticar. |
| SEG-02 | Estados: reposo (anillo pulsante, "Mira tu iPhone") → escaneando (línea de escaneo, "Reconociendo…") → listo (✓ con rebote, "¡Hola, {nombre}!", botón Entrar). | P:FaceID | Se recorren los tres estados en orden. |
| SEG-03 | Alternativa "Usar código de acceso" (código del dispositivo). | P:FaceID | Con Face ID fallido o no disponible, se puede entrar con el código. |

## INI — Inicio

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| INI-01 | Saludo "Hola, {nombre}" y periodo actual (`20 nov – 19 dic`); al tocar el periodo se elige otro. | P:Main | El texto del periodo sale de PER-02. |
| INI-02 | Avatar con iniciales que abre Ajustes. | P:Main, P:Perfil | Iniciales = primera letra de las dos primeras palabras del nombre; sin nombre, `?`. |
| INI-03 | Tarjeta de balance del periodo (ingresos − gastos), con mini-tarjetas de ingresos y gastos. | P:Main | El balance coincide con los movimientos del periodo. |
| INI-04 | Carrusel "Próximos pagos" (fijos y cuotas de deuda pendientes) con chip "En N días"; naranja si faltan ≤ 3 días. "Ver todos" lleva a Fijos. | P:Main | Ordenados por fecha; los ya pagados no aparecen. |
| INI-05 | Tarjeta "Intereses de tus deudas este mes" con barra de abono a capital frente a intereses (%). Lleva a Deudas. | P:Main | El total coincide con DEU-03. |
| INI-06 | "Últimos movimientos": el más reciente, con ícono, categoría y fecha relativa. | P:Main | Muestra el último movimiento registrado. |

## MOV — Movimientos

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| MOV-01 | Hoja "Nuevo movimiento": selector Gasto/Ingreso, monto grande, 8 categorías, fecha (por defecto hoy), nota opcional y botón Guardar. | R, P:NuevoMovimiento | Al guardar, se crea el movimiento y se cierra la hoja. |
| MOV-02 | Categorías de gasto: Comida, Transporte, Vivienda, Salud, Ocio, Educación, Servicios, Otros. De ingreso: Salario, Freelance, Ventas, Intereses, Regalo, Reembolso, Arriendo, Otros. | P:NuevoMovimiento | Al cambiar el tipo, se cambia la lista y se selecciona la primera categoría válida. |
| MOV-03 | Teclado numérico propio: 1–9, `000`, `0`, `⌫`; máximo 10 dígitos; un `0` inicial se reemplaza. | P:NuevoMovimiento | Con "0" y luego "5" queda 5; el dígito 11 se ignora. |
| MOV-04 | Lista agrupada por día ("Hoy", "Ayer", "26 de noviembre"). | P:Movimientos | Los grupos aparecen en orden descendente. |
| MOV-05 | Filtros Todos / Gastos / Ingresos (chips) y buscador por nombre o nota. | R, P:Movimientos | Cada filtro muestra solo su tipo. |
| MOV-06 | Hoja de periodo con pestañas *Mes financiero* (los últimos 5 periodos con su gasto) y *Año*. | R, P:Movimientos | Elegir un periodo filtra la lista. |
| MOV-07 | Vista anual: ingresos, gastos y ahorro del año, barras de gasto por periodo (12) y gastos por categoría con porcentaje. | R, P:Movimientos | Ahorro = ingresos − gastos del año. |
| MOV-08 | Sección "gastos por categoría" en la vista de periodo. | D §3 | La suma de las categorías es igual al gasto del periodo. |

## FIJ — Fijos (gastos e ingresos recurrentes)

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| FIJ-01 | Selector Gastos/Ingresos; botón "Agregar gasto fijo" o "Agregar ingreso fijo". | P:GastosFijos | El botón abre Nuevo fijo con el tipo ya elegido. |
| FIJ-02 | Resumen de gastos: "Comprometido este mes" (total), "de {ingresos fijos}", barra con % de los ingresos y "Pagado: $X". | R, P:GastosFijos | % = total de gastos fijos / total de ingresos fijos, redondeado. |
| FIJ-03 | Resumen de ingresos: "Ingresos fijos del mes", barra verde con el % recibido y "Recibido: $X". | P:GastosFijos | % = recibido / total. |
| FIJ-04 | Cada fila muestra nombre, monto, "Día N · En M días", ✓ para marcar pagado o recibido y campana de recordatorio. | P:GastosFijos | El ✓ cambia de estado con una animación de rebote. |
| FIJ-05 | El estado pagado/recibido se guarda **por periodo financiero**: al empezar un periodo nuevo, todo vuelve a estar pendiente. | Derivado de R + PER | Marcar como pagado en un periodo no afecta al siguiente. |
| FIJ-06 | Hoja "Nuevo fijo": Gasto/Ingreso, monto, nombre, frecuencia, día(s), recordatorio, resumen y Guardar. | R, P:NuevoFijo | Guarda y programa la notificación (FIJ-09). |
| FIJ-07 | Frecuencias: Mensual (día del mes, ×12), Quincenal (dos días, ×24), Semanal (día 1–7, ×52), Anual (×1). | P:NuevoFijo | La etiqueta del día cambia con la frecuencia. |
| FIJ-08 | Resumen: "Pagas/Recibes al año" = monto × pagos al año. Gasto: % mensual de los ingresos fijos (1 decimal). Ingreso: ingresos fijos resultantes por mes. | R, P:NuevoFijo | 120.000 mensual con 6.280.000 de ingresos → `1,9% al mes`. |
| FIJ-09 | Notificación local configurable de 1 a 10 días antes; se programa, actualiza o cancela al guardar, editar o borrar. | R, P:NuevoFijo | Los botones −/+ no bajan de 1 ni pasan de 10. |
| FIJ-10 | Muestra la próxima fecha de pago o de ingreso ("Hoy" / "En N días"). | P:NuevoFijo | Se calcula con la frecuencia y los días. |

## DEU — Deudas

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| DEU-01 | Tarjeta oscura "Intereses que pagas este mes", con el total adeudado y las cuotas del mes. | P:Deudas | Los totales salen de todas las deudas activas. |
| DEU-02 | Selector Avalancha / Bola de nieve que reordena la lista con animación; la primera lleva el chip "PAGA PRIMERO" y un borde de acento. Incluye una frase que explica la estrategia y un enlace "Ver plan →". | P:Deudas | Avalancha: mayor EA primero. Bola de nieve: menor saldo primero. |
| DEU-03 | Tarjeta de deuda: nombre, tipo, saldo, tasa EA y mensual, interés del mes "de {cuota}", "Terminas en N meses". | R, P:Deudas | Valores según CALC-01 a CALC-03. |
| DEU-04 | Hoja "Nueva deuda": tipo, nombre, saldo, cuota, tasa con selector **EA / MV**, día de pago y recordatorio. | R, P:NuevaDeuda | Guarda la deuda con todos los campos. |
| DEU-05 | Vista previa en vivo: interés del mes, abono a capital y fecha estimada de pago final. | R, P:NuevaDeuda | Se actualiza con cada tecla. |
| DEU-06 | Aviso si la cuota no cubre los intereses; en ese caso no se calcula la fecha final. | R | Con cuota ≤ interés se muestra el aviso. |
| DEU-07 | Selector de tipo (hoja): buscador sin tildes ni mayúsculas, secciones "Más usados" (con uso, de más a menos) y "Todos", "N deudas" o "Sin deudas aún", y "Crear tipo" si no hay coincidencia exacta. | R, P:NuevaDeuda | Buscar "vehiculo" encuentra "Crédito de vehículo". |
| DEU-08 | Tipos predeterminados con color: Tarjeta de crédito, Compra a cuotas, Libre inversión, Crédito de vehículo, Crédito de vivienda, Préstamo personal, Otro. | P:NuevaDeuda | Se crean la primera vez que abre la app. |
| DEU-09 | Al elegir "Préstamo personal" la tasa pasa a 0. | P:NuevaDeuda | El campo tasa muestra 0. |
| DEU-10 | Detalle: saldo actual, % pagado (respecto al monto inicial), cuadrícula 2×2 (tasa, cuota y día, próximo pago, fecha final y cuotas), reparto de la próxima cuota (capital / intereses %) y saldo proyectado (6 barras hasta 0). | R, P:DetalleDeuda | % pagado = 1 − saldo / monto inicial. |
| DEU-11 | Acciones del detalle: Editar deuda, Simular abono (abre el plan) y Registrar pago. | P:DetalleDeuda | Registrar pago baja el saldo en el abono a capital del mes. |
| DEU-12 | Plan de pago: estrategia, deslizador de abono extra mensual (0–500.000), meses para quedar libre, fecha final, intereses totales, ahorro frente a la otra estrategia y frente a extra = 0, y orden de pago con la fecha en que termina cada deuda. | R, P:BolaDeNieve | Valores según CALC-04. |
| DEU-13 | Intereses pagados por mes, por deuda y en total. | R | Visible en DEU-01 y DEU-03. |

## PER — Mes financiero

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| PER-01 | El día de inicio va de 1 a 28 y es configurable; los botones −/+ dan la vuelta (1 → 28, 28 → 1). | R, P:Perfil | Con día 1 y "−" queda 28. |
| PER-02 | Un movimiento con fecha `f` pertenece al periodo que empieza el último `diaInicio` ≤ `f` y termina el día anterior al siguiente inicio. | R, P:Perfil | Con inicio el día 20: el 29 de noviembre cae en `20 nov – 19 dic`. |
| PER-03 | Opción "día hábil anterior": si el inicio cae sábado, domingo o festivo de Colombia, el periodo empieza el día hábil anterior. | R | El 20 de diciembre de 2026 (domingo) pasa al viernes 18. |
| PER-04 | Festivos de Colombia: fijos, trasladables por Ley Emiliani al lunes siguiente y los que dependen de Pascua. | Derivado de PER-03 | La lista de 2026 coincide con el calendario oficial. |
| PER-05 | Ajustes muestra el periodo actual y "Tu próximo periodo empieza en N días ({fecha})". | P:Perfil | Singular cuando N = 1. |

## AJU — Ajustes

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| AJU-01 | Nombre con el que saluda la app (Inicio y Face ID) e iniciales. | R, P:Perfil | Cambiar el nombre actualiza el saludo. |
| AJU-02 | Mes financiero (PER-01, PER-03, PER-05). | R, P:Perfil | — |
| AJU-03 | Interruptor de Face ID. | R, P:Perfil | Apagado: la app abre sin pedir autenticación. |
| AJU-04 | Apariencia: claro / oscuro / automático. | R, P:Perfil | Se aplica a toda la app al instante. |
| AJU-05 | Moneda base (MON-01). | R, P:Perfil | — |
| AJU-06 | Notificaciones: activar o desactivar todas y pedir permiso. | R, P:Perfil | Al desactivar, se cancelan todas las pendientes. |
| AJU-07 | Tipos de deuda: cantidad y acceso a la lista. | R, P:Perfil | Muestra el número de tipos. |
| AJU-08 | Idioma: español o inglés; todos los textos de la app localizados. | Usuario | Cambiarlo traduce toda la app al instante, sin reiniciarla, con fechas y porcentajes del idioma; las categorías y los tipos predeterminados también se traducen. Por defecto, el idioma del sistema. |

## MON — Multimoneda

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| MON-01 | Moneda base elegible (COP por defecto); todo el formato la usa. | R | Con USD como base, todos los montos usan `.currency(code: "USD")` y conservan el locale `es_CO`. |
| MON-02 | Al registrar un movimiento se puede elegir otra moneda; se convierte a la base **al guardar** y se guardan el monto original, la moneda y la tasa usada. | Decisión del usuario | Cambiar las tasas después no altera los totales guardados. |
| MON-03 | Tasas con `URLSession` + `async/await` desde `open.er-api.com` (sin API key), con atribución visible. | R | Solo se envía el código de la moneda base. |
| MON-04 | Caché en disco de la última respuesta; sin conexión se usa la caché y se muestra la fecha de la tasa. Sin caché y sin conexión, la opción de otra moneda queda deshabilitada con un mensaje. | Derivado de MON-03 | En modo avión con caché, se puede guardar un movimiento en USD. |

## CALC — Cálculos (lógica pura, con pruebas)

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| CALC-01 | Tasa mensual: EA → `(1 + EA)^(1/12) − 1`; **MV → se usa directa** (tasa mensual). | R, P:NuevaDeuda | 28,5 % EA → 2,11 % mensual. |
| CALC-02 | Interés del mes = saldo × tasa mensual; abono a capital = cuota − interés. | R | 8.400.000 al 17,2 % EA → interés de 111.836 (el texto fijo del diseño, 111.700, usa la tasa redondeada a 1,33 %). |
| CALC-03 | Meses para terminar = `ceil(−log(1 − r·saldo/cuota) / log(1 + r))`; con r = 0, `ceil(saldo/cuota)`; con cuota ≤ interés, sin resultado. | R, P:NuevaDeuda | Préstamo del banco → 27 meses. |
| CALC-04 | Simulación del plan, cada mes: 1) se causa interés en todas las deudas con saldo, 2) se paga la cuota mínima de cada una, 3) el resto del presupuesto (suma de cuotas + extra) va a las deudas en el orden de la estrategia; una deuda termina cuando el saldo es ≤ 0,5. Tope de 240 meses. | R, P:BolaDeNieve | Con los datos del diseño (Visa, Préstamo, Celular, extra 200.000), da los mismos meses e intereses que el `simulate()` en JS. |
| CALC-05 | Fijos: pagos al año por frecuencia, mensualizado = monto × pagos / 12, costo anual, % de los ingresos. | P:NuevoFijo | Quincenal de 100.000 → 200.000 al mes. |

## UX — Diseño, animación y accesibilidad

| ID | Requisito | Fuente | CA |
|---|---|---|---|
| UX-01 | Componentes: tarjeta, tarjeta de balance, selector segmentado, chip, hoja inferior, fila de lista, interruptor, barra de progreso y barra de pestañas, con las medidas de la tabla. | D §2 | Coinciden con los `.dc.html`. |
| UX-02 | Animaciones: entrada en cascada (0,06 s entre bloques), barras que se llenan (1 s), hoja con rebote, botón presionado (escala 0,95–0,96), segmentado que se desliza, "pop" en ✓ y Face ID, y reordenar deudas. | D §4 | Visibles en el simulador. |
| UX-03 | Con *Reducir movimiento* activo, solo fundidos y sin desplazamientos. | D §4 | Verificado con el ajuste de accesibilidad. |
| UX-04 | Contraste de texto de al menos 4,5:1. | D §5 | Los tokens ya lo cumplen. |
| UX-05 | `accessibilityLabel` en los botones de solo ícono (Cerrar, Volver, Agregar deuda, Editar deuda, Borrar…). | D §5 | VoiceOver lee cada botón. |
| UX-06 | Montos leídos como moneda; Dynamic Type; `minimumScaleFactor(0.7)` en los montos grandes. | D §5 | Con el texto más grande, los montos no se cortan. |

## Fuera de alcance (v1)
Del README, "Próximas mejoras": administrador de tipos de deuda (renombrar, ocultar, unir), presupuestos por categoría, exportar a CSV, widget y sincronización con iCloud.
