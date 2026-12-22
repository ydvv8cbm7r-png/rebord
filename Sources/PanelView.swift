import AppKit
import SwiftUI

/// Le panneau qui se déroule depuis l'icône de la barre des menus.
struct PanelView: View {
    @ObservedObject var model: AppModel
    let live: LiveTouch

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Picker("Onglet", selection: $model.tab) {
                Text("Contrôles").tag(PanelTab.controls)
                Text("Réglages").tag(PanelTab.settings)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if model.tab == .controls {
                controls
            } else {
                settings
            }
            footer
        }
        .padding(16)
        .frame(width: 320)
    }

    private var header: some View {
        HStack(spacing: 10) {
            IconTile(symbol: "rectangle.and.hand.point.up.left", color: .indigo, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text("Rebord").font(.system(size: 17, weight: .bold, design: .rounded))
                Text(status)
                    .font(.caption)
                    .foregroundColor(model.trackpadFound ? .secondary : .red)
            }
            Spacer()
            Toggle("Activé", isOn: $model.enabled)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var status: String {
        if !model.trackpadFound { return "Aucun trackpad intégré détecté" }
        return model.enabled ? "Activé" : "En pause"
    }

    private var controls: some View {
        VStack(spacing: 10) {
            Card {
                TrackpadArt(live: live, edgeWidth: model.edgeWidth,
                            swapped: model.swapped, video: model.video)
            }
            if model.video && !model.canPressKeys {
                permissionCard
            }
            Card {
                levelRow(.volume)
                levelRow(.brightness)
            }
        }
    }

    private var permissionCard: some View {
        Card {
            HStack(alignment: .top, spacing: 10) {
                IconTile(symbol: "lock.shield", color: videoColor, size: 28)
                Text("Pour la vidéo, autorise Rebord dans Accessibilité. S'il y est déjà activé, retire-le avec « − » puis recommence.")
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Autoriser…") { model.askForAccessibility() }
                    .buttonStyle(.borderedProminent)
                Button("Ouvrir les réglages") { model.openAccessibilitySettings() }
            }
            .controlSize(.small)
        }
    }

    private func levelRow(_ kind: LevelKind) -> some View {
        let level = model.level(kind)
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(kind.title).font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(level.map(percent) ?? "indisponible")
                    .font(.system(size: 12))
                    .monospacedDigit()
                    .foregroundColor(.secondary)
            }
            CapsuleSlider(value: level, color: kind.color, symbol: kind.symbol(for: level)) {
                model.setLevel(kind, to: $0)
            }
        }
    }

    private var settings: some View {
        VStack(spacing: 10) {
            Card {
                settingSlider("Sensibilité son et lumière", value: $model.sensitivity, in: 0.5...2.5,
                              text: "×" + model.sensitivity.formatted(.number.precision(.fractionLength(2))))
                settingSlider("Largeur des bords", value: $model.edgeWidth, in: 0.02...0.10,
                              text: percent(model.edgeWidth))
                settingSlider("Vitesse de la vidéo", value: $model.videoSteps, in: 6...30,
                              text: "\(Int(model.videoSteps.rounded())) sauts")
                    .disabled(!model.video)
            }
            Card {
                switchRow("Vidéo sur le bord du bas", $model.video)
                switchRow("Inverser les côtés", $model.swapped)
                switchRow("Afficher à l'écran", $model.showHUD)
                Picker("Position", selection: $model.hudAtTop) {
                    Text("En haut").tag(true)
                    Text("En bas").tag(false)
                }
                .pickerStyle(.segmented)
                .disabled(!model.showHUD)
                switchRow("Ouvrir au démarrage", Binding(get: { model.openAtLogin },
                                                         set: { model.setOpenAtLogin($0) }))
                Button("Redétecter le trackpad") { model.redetect() }
                    .controlSize(.small)
            }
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

    private func switchRow(_ title: String, _ isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: isOn)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }

    private var footer: some View {
        HStack {
            Text("Rebord \(version)")
                .font(.caption2)
                .foregroundColor(.secondary)
            Spacer()
            Button("Quitter") { NSApp.terminate(nil) }
                .controlSize(.small)
                .help("Pour relancer : Cmd + Espace, puis « Rebord »")
        }
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }
}
