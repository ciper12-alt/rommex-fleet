import SwiftUI
import UIKit

@MainActor
final class RepellerViewModel: ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var secondsLeft = 0
    @Published var errorMessage: String?

    @Published var mode: ToneMode = .pulse {
        didSet { generator.mode = mode }
    }
    @Published var frequency: Double = 18_000 {
        didSet { generator.frequency = frequency }
    }
    @Published var volume: Double = 0.9 {
        didSet { generator.amplitude = volume }
    }
    @Published var strobe = true {
        didSet { if isActive { strobe ? flashlight.startStrobe() : flashlight.stopStrobe() } }
    }
    /// Duración máxima de cada activación, por bienestar animal y para no gastar batería.
    @Published var duration = 15

    let durations = [5, 15, 30, 60]
    let presets: [(name: String, hz: Double)] = [
        ("15 kHz", 15_000), ("18 kHz", 18_000), ("20 kHz", 20_000), ("22 kHz", 22_000)
    ]

    private let generator = ToneGenerator()
    private let flashlight = Flashlight()
    private var countdown: Timer?

    var frequencyRange: ClosedRange<Double> { 8_000...max(20_000, generator.maxFrequency) }
    var hasFlashlight: Bool { flashlight.isAvailable }

    init() {
        generator.mode = mode
        generator.frequency = frequency
        generator.amplitude = volume
    }

    func toggle() {
        isActive ? stop() : start()
    }

    func start() {
        do {
            try generator.start()
        } catch {
            errorMessage = "No se pudo iniciar el audio: \(error.localizedDescription)"
            return
        }
        isActive = true
        secondsLeft = duration
        if strobe { flashlight.startStrobe() }
        UIApplication.shared.isIdleTimerDisabled = true
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()

        countdown?.invalidate()
        countdown = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.secondsLeft -= 1
                if self.secondsLeft <= 0 { self.stop() }
            }
        }
    }

    func stop() {
        countdown?.invalidate()
        countdown = nil
        generator.stop()
        flashlight.stopStrobe()
        isActive = false
        secondsLeft = 0
        UIApplication.shared.isIdleTimerDisabled = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
