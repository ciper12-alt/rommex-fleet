import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: RepellerViewModel
    @State private var showInfo = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    BigButton()
                    modeSection
                    if model.mode.usesFrequency { frequencySection }
                    volumeSection
                    optionsSection
                    Text("Úsalo solo para disuadir a un perro que se acerca de forma amenazante. No lo uses con tu mascota ni para molestar animales.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(
                LinearGradient(colors: [Color(red: 0.08, green: 0.09, blue: 0.13), .black],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Ahuyenta Perros")
            .toolbar {
                Button { showInfo = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel("Información y consejos")
            }
            .sheet(isPresented: $showInfo) { InfoView() }
            .alert("Error",
                   isPresented: Binding(get: { model.errorMessage != nil },
                                        set: { if !$0 { model.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
    }

    private var modeSection: some View {
        Card(title: "Modo", systemImage: "waveform") {
            Picker("Modo", selection: $model.mode) {
                ForEach(ToneMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            Text(model.mode.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var frequencySection: some View {
        Card(title: "Frecuencia", systemImage: "dial.medium") {
            HStack {
                Text(String(format: "%.1f kHz", model.frequency / 1000))
                    .font(.system(.title, design: .rounded).monospacedDigit().bold())
                Spacer()
                Text(model.frequency >= 17_000 ? "Casi inaudible para personas" : "Audible")
                    .font(.caption)
                    .foregroundStyle(model.frequency >= 17_000 ? .green : .orange)
            }
            Slider(value: $model.frequency, in: model.frequencyRange, step: 100)
            HStack {
                ForEach(model.presets, id: \.hz) { preset in
                    Button(preset.name) { model.frequency = min(preset.hz, model.frequencyRange.upperBound) }
                        .buttonStyle(.bordered)
                        .tint(model.frequency == preset.hz ? .accentColor : .gray)
                        .font(.caption)
                }
            }
        }
    }

    private var volumeSection: some View {
        Card(title: "Intensidad", systemImage: "speaker.wave.3.fill") {
            HStack {
                Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                Slider(value: $model.volume, in: 0.1...1)
                Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
            }
            Text("Sube también el volumen del iPhone con los botones laterales.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var optionsSection: some View {
        Card(title: "Opciones", systemImage: "slider.horizontal.3") {
            if model.hasFlashlight {
                Toggle(isOn: $model.strobe) {
                    Label("Linterna estroboscópica", systemImage: "flashlight.on.fill")
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Label("Apagado automático", systemImage: "timer")
                Picker("Apagado automático", selection: $model.duration) {
                    ForEach(model.durations, id: \.self) { Text("\($0) s").tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

// MARK: - Botón principal

private struct BigButton: View {
    @EnvironmentObject private var model: RepellerViewModel
    @State private var pulse = false

    var body: some View {
        Button(action: model.toggle) {
            ZStack {
                if model.isActive {
                    ForEach(0..<3) { i in
                        Circle()
                            .stroke(Color.red.opacity(0.5), lineWidth: 3)
                            .scaleEffect(pulse ? 1.5 : 1)
                            .opacity(pulse ? 0 : 1)
                            .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)
                                .delay(Double(i) * 0.45), value: pulse)
                    }
                }
                Circle()
                    .fill(model.isActive
                          ? LinearGradient(colors: [.red, Color(red: 0.6, green: 0, blue: 0)], startPoint: .top, endPoint: .bottom)
                          : LinearGradient(colors: [.orange, Color(red: 0.85, green: 0.35, blue: 0)], startPoint: .top, endPoint: .bottom))
                    .shadow(color: (model.isActive ? Color.red : Color.orange).opacity(0.6), radius: 24)
                VStack(spacing: 6) {
                    Image(systemName: model.isActive ? "stop.fill" : "dog.fill")
                        .font(.system(size: 54, weight: .bold))
                    Text(model.isActive ? "DETENER" : "AHUYENTAR")
                        .font(.system(.title2, design: .rounded).bold())
                    if model.isActive {
                        Text("\(model.secondsLeft) s")
                            .font(.system(.headline, design: .rounded).monospacedDigit())
                            .opacity(0.85)
                    }
                }
                .foregroundStyle(.white)
            }
            .frame(width: 220, height: 220)
            .padding(.vertical, 30)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.isActive ? "Detener" : "Ahuyentar")
        .onChange(of: model.isActive) { active in pulse = active }
    }
}

// MARK: - Tarjeta reutilizable

private struct Card<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Información

private struct InfoView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Cómo funciona") {
                    Text("Los perros oyen hasta unos 45 kHz, mucho más que las personas (≈ 17–20 kHz). La app emite tonos agudos y molestos para ellos, junto con destellos de luz, para que se alejen.")
                }
                Section("Limitaciones reales") {
                    Text("El altavoz del iPhone pierde mucha potencia por encima de 18–20 kHz y no puede emitir verdadero ultrasonido (el máximo teórico es 24 kHz). El efecto varía mucho según el perro; algunos lo ignoran por completo.")
                    Text("Si el perro no reacciona con los tonos agudos, prueba el modo **Alarma**: es audible para todos, pero es el que más volumen consigue.")
                }
                Section("Ante un perro agresivo") {
                    Label("No corras ni le des la espalda.", systemImage: "figure.stand")
                    Label("Evita mirarlo fijamente a los ojos.", systemImage: "eye.slash")
                    Label("Retrocede despacio y de lado.", systemImage: "arrow.uturn.backward")
                    Label("Interpón un objeto (mochila, bolso, bicicleta).", systemImage: "bag.fill")
                    Label("Habla con voz firme y grave: «¡No!», «¡Fuera!».", systemImage: "speaker.wave.2")
                }
                Section("Uso responsable") {
                    Text("Usa activaciones cortas. No apuntes el teléfono pegado a la oreja de un animal, no lo uses con tu propia mascota ni para molestar a perros que no representan un peligro. Esta app no garantiza tu seguridad.")
                }
            }
            .navigationTitle("Información")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(RepellerViewModel())
        .preferredColorScheme(.dark)
}
