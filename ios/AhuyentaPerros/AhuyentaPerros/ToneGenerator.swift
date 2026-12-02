import AVFoundation

/// Modos de sonido disponibles.
enum ToneMode: String, CaseIterable, Identifiable {
    case continuous
    case pulse
    case sweep
    case alarm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .continuous: return "Continuo"
        case .pulse: return "Pulsos"
        case .sweep: return "Barrido"
        case .alarm: return "Alarma"
        }
    }

    var detail: String {
        switch self {
        case .continuous: return "Tono agudo constante en la frecuencia elegida."
        case .pulse: return "Ráfagas cortas e intermitentes, más difíciles de ignorar."
        case .sweep: return "La frecuencia sube de forma repetida hasta la elegida (3 kHz de recorrido)."
        case .alarm: return "Sirena audible (1,5–3,2 kHz) muy fuerte. La que mejor suena por el altavoz del iPhone."
        }
    }

    /// El modo alarma usa su propio rango de frecuencias.
    var usesFrequency: Bool { self != .alarm }
}

/// Genera tonos en tiempo real con AVAudioEngine.
///
/// Los parámetros se leen desde el hilo de audio; son valores simples
/// y una lectura "a medio escribir" no tiene consecuencias audibles.
final class ToneGenerator {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private(set) var sampleRate: Double = 48_000

    // Parámetros (escritos desde la UI, leídos en el hilo de audio)
    var frequency: Double = 18_000
    var amplitude: Double = 0.9
    var mode: ToneMode = .pulse
    private var isOn = false

    // Estado del render (solo hilo de audio)
    private var phase: Double = 0
    private var time: Double = 0
    private var currentGain: Double = 0

    private var stopGeneration = 0

    /// Frecuencia máxima representable a la frecuencia de muestreo actual.
    var maxFrequency: Double { sampleRate / 2 - 1_000 }

    func start() throws {
        let session = AVAudioSession.sharedInstance()
        // .playback suena aunque el interruptor de silencio esté activado.
        try session.setCategory(.playback, mode: .default, options: [])
        try? session.setPreferredSampleRate(48_000)
        try session.setActive(true)

        if sourceNode == nil {
            sampleRate = session.sampleRate > 0 ? session.sampleRate : 48_000
            setupNode()
        }
        stopGeneration += 1
        isOn = true
        if !engine.isRunning {
            engine.prepare()
            try engine.start()
        }
    }

    func stop() {
        isOn = false
        stopGeneration += 1
        let generation = stopGeneration
        // Deja que el volumen baje suavemente antes de pausar el motor (evita "clics").
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, self.stopGeneration == generation, !self.isOn else { return }
            self.engine.pause()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func setupNode() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let twoPi = 2.0 * Double.pi

        let node = AVAudioSourceNode(format: format) { [unowned self] _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let sr = self.sampleRate
            let target = self.isOn ? self.amplitude : 0
            let mode = self.mode
            let base = min(self.frequency, self.maxFrequency)
            let dt = 1.0 / sr
            // Suavizado de ganancia de ~20 ms
            let smoothing = 1.0 - exp(-1.0 / (0.02 * sr))

            for frame in 0..<Int(frameCount) {
                self.currentGain += (target - self.currentGain) * smoothing

                var freq = base
                var gate = 1.0

                switch mode {
                case .continuous:
                    break

                case .pulse:
                    // 150 ms encendido / 150 ms apagado, con rampas de 5 ms
                    let t = self.time.truncatingRemainder(dividingBy: 0.3)
                    let ramp = 0.005
                    if t < ramp { gate = t / ramp }
                    else if t < 0.15 - ramp { gate = 1 }
                    else if t < 0.15 { gate = (0.15 - t) / ramp }
                    else { gate = 0 }

                case .sweep:
                    // Sube 3 kHz en 0,5 s y vuelve a empezar
                    let p = self.time.truncatingRemainder(dividingBy: 0.5) / 0.5
                    freq = max(1_000, base - 3_000 * (1 - p))

                case .alarm:
                    let p = 0.5 - 0.5 * cos(twoPi * self.time / 0.8)
                    freq = 1_500 + 1_700 * p
                }

                self.phase += twoPi * freq * dt
                if self.phase >= twoPi { self.phase -= twoPi }

                var sample = sin(self.phase)
                if mode == .alarm {
                    // Onda casi cuadrada: suena más fuerte y áspera
                    sample = max(-1, min(1, sample * 3)) * 0.8
                }

                let value = Float(sample * gate * self.currentGain)
                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = value
                }

                self.time += dt
                // 960 s es múltiplo de todos los periodos usados: evita perder precisión.
                if self.time >= 960 { self.time -= 960 }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 1.0
        sourceNode = node
    }
}
