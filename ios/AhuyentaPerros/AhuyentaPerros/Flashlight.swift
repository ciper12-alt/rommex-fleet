import AVFoundation

/// Controla la linterna del iPhone para un efecto estroboscópico.
/// Encender la linterna no requiere permiso de cámara.
final class Flashlight {
    private var timer: Timer?
    private var lit = false

    var isAvailable: Bool {
        AVCaptureDevice.default(for: .video)?.hasTorch ?? false
    }

    func startStrobe(hz: Double = 8) {
        stopStrobe()
        guard isAvailable else { return }
        let interval = 1.0 / (hz * 2)
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.lit.toggle()
            self.setTorch(self.lit)
        }
    }

    func stopStrobe() {
        timer?.invalidate()
        timer = nil
        lit = false
        setTorch(false)
    }

    private func setTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            if on {
                try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
            } else {
                device.torchMode = .off
            }
            device.unlockForConfiguration()
        } catch {
            // La linterna puede estar ocupada (p. ej. por la cámara); se ignora.
        }
    }
}
