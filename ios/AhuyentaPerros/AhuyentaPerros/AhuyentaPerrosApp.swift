import SwiftUI

@main
struct AhuyentaPerrosApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = RepellerViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { phase in
            // Al salir de la app se detiene todo (sonido y linterna).
            if phase != .active, model.isActive { model.stop() }
        }
    }
}
