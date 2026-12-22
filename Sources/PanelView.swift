import AppKit
import SwiftUI

/// Le panneau qui se déroule depuis l'icône de la barre des menus.
struct PanelView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            Divider()
            levels
            Divider()
            settings
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 300)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Rebord").font(.headline)
                Spacer()
                Toggle("Activé", isOn: $model.enabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            Text(hint)
                .font(.caption)
                .foregroundColor(.secondary)
            if !model.trackpadFound {
                Text("Aucun trackpad intégré détecté")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }

    private var hint: String {
        model.swapped ? "Bord gauche : volume · bord droit : luminosité"
                      : "Bord droit : volume · bord gauche : luminosité"
    }

    private var levels: some View {
        VStack(alignment: .leading, spacing: 8) {
            levelRow(.volume)
            levelRow(.brightness)
        }
    }

    private func levelRow(_ kind: LevelKind) -> some View {
        let level = model.level(kind)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: kind.symbol(for: level))
                    .frame(width: 20)
                Text(kind.title)
                Spacer()
                Text(level.map(percent) ?? "indisponible")
                    .monospacedDigit()
                    .foregroundColor(.secondary)
            }
            Slider(value: Binding(get: { model.level(kind) ?? 0 },
                                  set: { model.setLevel(kind, to: $0) }),
                   in: 0...1)
                .disabled(level == nil)
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 8) {
            settingSlider("Sensibilité", value: $model.sensitivity, in: 0.5...2.5,
                          text: "×" + model.sensitivity.formatted(.number.precision(.fractionLength(2))))
            settingSlider("Largeur du bord", value: $model.edgeWidth, in: 0.02...0.10,
                          text: percent(model.edgeWidth))
            Toggle("Inverser les côtés", isOn: $model.swapped)
            Toggle("Afficher le niveau à l'écran", isOn: $model.showHUD)
            Picker("Position", selection: $model.hudAtTop) {
                Text("En haut").tag(true)
                Text("En bas").tag(false)
            }
            .pickerStyle(.segmented)
            .disabled(!model.showHUD)
            Toggle("Ouvrir au démarrage", isOn: Binding(get: { model.openAtLogin },
                                                        set: { model.setOpenAtLogin($0) }))
        }
    }

    private func settingSlider(_ title: String, value: Binding<Double>,
                               in range: ClosedRange<Double>, text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(text)
                    .monospacedDigit()
                    .foregroundColor(.secondary)
            }
            Slider(value: value, in: range)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("Redétecter le trackpad") { model.redetect() }
                Spacer()
                Button("Quitter") { NSApp.terminate(nil) }
            }
            Text("Rebord \(version)")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }
}
