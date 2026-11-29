# Guía de diseño — MisFinanzas

Referencia para implementar la interfaz en SwiftUI. Las pantallas de origen están en `docs/disenos/claro/` y `docs/disenos/oscuro/` (archivos `.dc.html` del lienzo de diseño; el marcado y los estilos en línea muestran medidas y colores exactos, y el bloque `<script>` al final de cada archivo muestra la lógica de ejemplo).

Lienzo interactivo: https://claude.ai/artifact/EBCbWw3wQwrKPzrEbFbykP

---

## 1. Fundamentos

**Tamaño base:** iPhone 390 × 844 pt. Margen lateral 20 pt. Separación entre bloques 14–18 pt.

### Tipografía
Diseñada con **Plus Jakarta Sans**. En la app se puede usar esa fuente (incluida en el bundle) o **SF Pro** con los mismos tamaños y pesos.

| Uso | Tamaño | Peso |
|---|---|---|
| Monto principal (balance, ahorro) | 32–36 | ExtraBold (800) |
| Título de pantalla | 22–26 | ExtraBold (800) |
| Título de sección | 16–17 | Bold (700) |
| Texto de lista / botones | 14–15 | SemiBold–Bold (600–700) |
| Texto secundario | 12–13 | Medium (500) |
| Etiquetas pequeñas | 11 | SemiBold (600) |

Los montos usan `letterSpacing` de −0,02 em y formato COP: `$ 2.450.000` (locale `es_CO`).

### Colores

| Token | Claro | Oscuro | Uso |
|---|---|---|---|
| `fondo` | `#F4F6FB` | `#0B1020` | Fondo de pantalla |
| `superficie` | `#FFFFFF` | `#151B2E` | Tarjetas, hojas |
| `superficieSuave` | `#EEF1F6` | `#232B42` | Separadores, pistas de selectores |
| `texto` | `#0F172A` | `#F1F5F9` | Texto principal |
| `textoSecundario` | `#5B6478` | `#94A3B8` | Texto secundario |
| `acento` | `#2F5BFF` | `#2F5BFF` (texto: `#8EA6FF`) | Marca, botones, selección |
| `acentoSuave` | `#E3E9FF` / `#EEF2FF` | `#1E2A55` / `#1A2350` | Fondos de selección |
| `ingreso` | `#15803D` (fondo `#DCFCE7`) | `#4ADE80` (fondo `#12301F`) | Ingresos, pagado, recibido |
| `gasto` / `interés` | `#C2410C` (fondo `#FFEDD5`, barra `#EA580C`) | `#FB923C` (fondo `#3A2412`) | Gastos, intereses, alertas de pago |
| `éxito` | `#16A34A` | `#16A34A` | Checks, interruptores encendidos |

Reglas: ingreso siempre con `+` y verde; gasto con `−`. Naranja y verde además difieren en luminosidad, así que no dependen solo del color.

### Formas y elevación
- Radios: tarjetas 20–26, botones e inputs 14–18, chips 99 (píldora), hojas inferiores 32 (solo arriba).
- Sombra solo en elementos de acento: `0 18 40 −18 rgba(47,91,255,.7)` (tarjeta azul) y en el botón `+` central.
- Áreas táctiles mínimas de 44 pt.

---

## 2. Componentes

| Componente | Descripción | SwiftUI sugerido |
|---|---|---|
| **Tarjeta** | Fondo `superficie`, radio 20–24, padding 14–18 | `RoundedRectangle` + `background` |
| **Tarjeta de balance** | Fondo `acento`, texto blanco, dos mini-tarjetas blancas al 16 % | Vista propia |
| **Selector segmentado** | Pista `superficieSuave`, opción activa en `superficie` con sombra suave | Propio con `matchedGeometryEffect` |
| **Chip de filtro** | Píldora 38 pt; activo en `acento` con texto blanco | `Button` con estilo propio |
| **Hoja inferior** | Sube desde abajo, tirador 40×5, fondo atenuado | `.sheet` con `presentationDetents` o vista propia |
| **Fila de lista** | Ícono 38–44 en cuadro de color suave + título + subtítulo + monto | `HStack` |
| **Interruptor** | 52×32, verde cuando está activo | `Toggle` con `.tint(.green)` |
| **Barra de progreso** | Alto 6–12, radio píldora, se llena al aparecer | `Capsule` + animación de ancho |
| **Barra de pestañas** | 5 ítems; el `+` central es un botón elevado de 60 pt | `TabView` con botón central superpuesto |

---

## 3. Pantallas

| Archivo | Pantalla | Puntos clave |
|---|---|---|
| `FaceID` | Bloqueo | Ícono con anillo pulsante → línea de escaneo → ✓ con rebote → "¡Hola, {nombre}!" |
| `Main` | Inicio | Periodo (`20 nov – 19 dic`), balance del periodo, próximos pagos (carrusel), intereses del mes, último movimiento. El avatar abre Ajustes |
| `Movimientos` | Movimientos | Buscador, chips, gastos por categoría. Botón de periodo → hoja con *Mes financiero* / *Año*. Vista anual: ahorro, barras por periodo, categorías |
| `NuevoMovimiento` | Nuevo movimiento | Hoja: Gasto/Ingreso, monto grande, categorías, fecha, nota, teclado numérico |
| `GastosFijos` | Fijos | Segmentado Gastos/Ingresos, resumen con barra, lista con ✓ (pagado/recibido) y campana de recordatorio |
| `NuevoFijo` | Nuevo fijo | Gasto/Ingreso, monto, nombre, frecuencia (mensual/quincenal/semanal/anual), día(s), recordatorio con días antes, resumen anual y % de ingresos |
| `Deudas` | Deudas | Intereses del mes (tarjeta oscura), selector Avalancha/Bola de nieve, tarjetas con nombre + tipo, tasa EA/mensual, interés del mes, meses restantes |
| `NuevaDeuda` | Nueva deuda | Campo Tipo → hoja con buscador, "Más usados", "Todos" y "Crear tipo"; nombre, saldo, cuota, tasa EA/MV, día, vista previa en vivo, recordatorio |
| `DetalleDeuda` | Detalle | Saldo y % pagado, datos en cuadrícula 2×2, reparto de la próxima cuota, saldo proyectado en barras |
| `BolaDeNieve` | Plan de pago | Estrategia, deslizador de abono extra (0–500.000), meses para quedar libre, intereses totales, ahorro, orden de pago con fechas |
| `Perfil` | Ajustes | Nombre e iniciales, mes financiero (día −/+, periodo actual, día hábil anterior), Face ID y otras preferencias |

**Navegación:** pestañas Inicio · Movimientos · `+` (nuevo movimiento) · Fijos · Deudas. El `+` de cada sección abre su propia hoja (nuevo fijo, nueva deuda).

---

## 4. Animaciones

| Efecto en el diseño | Valores | SwiftUI |
|---|---|---|
| Entrada en cascada de tarjetas | subir 14 pt + aparecer, 0,6 s, retraso 0,06 s entre bloques | `.transition(.move(edge: .bottom).combined(with: .opacity))` + `.animation(.spring(response: 0.5, dampingFraction: 0.85).delay(i * 0.06))` |
| Barras que se llenan | 1 s, curva `(.2,.8,.2,1)` | `withAnimation(.easeOut(duration: 1))` sobre el ancho/alto |
| Hoja inferior | 0,55 s con leve rebote | `.sheet` nativa o `.spring(response: 0.45, dampingFraction: 0.8)` |
| Botón presionado | escala 0,95–0,96, 0,15 s | `ButtonStyle` propio con `scaleEffect` |
| Selector segmentado | fondo que se desliza, 0,3 s | `matchedGeometryEffect` |
| ✓ de pagado / Face ID | "pop" de 0,4 → 1,08 → 1 | `.spring(response: 0.35, dampingFraction: 0.55)` |
| Reordenar deudas al cambiar estrategia | cambio de orden suave | `withAnimation(.spring())` + `ForEach` con `id` estable |

Respetar **Reducir movimiento** (`@Environment(\.accessibilityReduceMotion)`): sin desplazamientos, solo fundidos.

---

## 5. Accesibilidad
- Contraste mínimo 4,5:1 en texto (los colores de la tabla ya lo cumplen).
- Botones solo con ícono con `accessibilityLabel` (Cerrar, Volver, Agregar deuda…).
- Montos leídos como moneda: `Text(monto, format: .currency(code: "COP"))`.
- Soporte de Dynamic Type: los montos grandes pueden usar `minimumScaleFactor(0.7)`.
