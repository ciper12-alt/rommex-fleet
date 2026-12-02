# Ahuyenta Perros (iOS)

App para iPhone (SwiftUI, iOS 16+) que emite tonos agudos y destellos de linterna para disuadir a perros que se acercan de forma amenazante.

## Funciones

- **Botón grande AHUYENTAR / DETENER**, con vibración al pulsarlo.
- **4 modos de sonido** generados en tiempo real con `AVAudioEngine`:
  - *Continuo*: tono fijo en la frecuencia elegida.
  - *Pulsos*: ráfagas de 150 ms (modo por defecto).
  - *Barrido*: la frecuencia sube 3 kHz dos veces por segundo.
  - *Alarma*: sirena audible de 1,5–3,2 kHz, la que más volumen consigue.
- **Frecuencia ajustable** de 8 kHz hasta casi 24 kHz, con atajos de 15/18/20/22 kHz.
- **Linterna estroboscópica** (8 Hz) opcional.
- **Apagado automático** a los 5/15/30/60 s, y se detiene sola al salir de la app.
- Suena aunque el interruptor de silencio esté activado.
- Pantalla de información con las limitaciones y consejos ante un perro agresivo.

## Cómo instalarla en tu iPhone

Necesitas un Mac con **Xcode 16 o posterior**.

1. Abre `ios/AhuyentaPerros/AhuyentaPerros.xcodeproj`.
2. Selecciona el target **AhuyentaPerros** → *Signing & Capabilities* → elige tu *Team* (sirve una Apple ID gratuita). Si da error, cambia el *Bundle Identifier* (p. ej. `com.tunombre.ahuyentaperros`).
3. Conecta el iPhone, elígelo como destino y pulsa ▶︎ (Run).
4. La primera vez, en el iPhone: *Ajustes → General → VPN y gestión de dispositivos* → confía en tu certificado de desarrollador. Si se pide, activa el *Modo de desarrollador*.

> El sonido ultrasónico no se oye bien en el simulador; pruébala en un iPhone real.

## Limitaciones

- El altavoz del iPhone pierde mucha potencia por encima de 18–20 kHz y no emite verdadero ultrasonido (máximo teórico 24 kHz con muestreo a 48 kHz).
- La reacción depende mucho del perro: no garantiza tu seguridad.
- Úsala de forma responsable: activaciones cortas, nunca con tu mascota ni para molestar animales.

## Estructura

```
AhuyentaPerros/
├── AhuyentaPerrosApp.swift   Punto de entrada; detiene todo al salir de la app
├── ContentView.swift         Interfaz (botón, modos, frecuencia, opciones, info)
├── RepellerViewModel.swift   Estado, temporizador y coordinación
├── ToneGenerator.swift       Síntesis de audio en tiempo real
├── Flashlight.swift          Efecto estroboscópico con la linterna
└── Assets.xcassets           Color de acento e icono (añade una imagen de 1024×1024)
```
