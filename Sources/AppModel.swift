import AppKit
import ApplicationServices
import Combine
import ServiceManagement

/// Les niveaux réglables.
enum LevelKind {
    case volume, brightness, keyboard

    var title: String {
        switch self {
        case .volume: return "Volume"
        case .brightness: return "Luminosité"
        case .keyboard: return "Clavier"
        }
    }

    /// Symbole système (SF Symbols) qui correspond au niveau.
    func symbol(for level: Double?) -> String {
        let level = level ?? 0.5
        switch self {
        case .volume:
            if level <= 0 { return "speaker.slash.fill" }
            if level < 0.34 { return "speaker.wave.1.fill" }
            if level < 0.67 { return "speaker.wave.2.fill" }
            return "speaker.wave.3.fill"
        case .brightness:
            return level < 0.5 ? "sun.min.fill" : "sun.max.fill"
        case .keyboard:
            return "keyboard"
        }
    }
}

/// 0.42 devient « 42 % ».
func percent(_ value: Double) -> String { "\(Int((value * 100).rounded())) %" }

/// Emplacement de l'affichage à l'écran.
enum HUDPosition: Int { case topRight, top, bottom }

/// Onglet affiché dans le panneau.
enum PanelTab { case controls, settings }

/// Réglages de l'app et niveaux affichés dans le panneau.
/// Chaque réglage est enregistré dès qu'il change.
@MainActor
final class AppModel: ObservableObject {
    private let defaults = UserDefaults.standard

    // Les clés « disabled » et « swapped » viennent de la version 0.1.
    @Published var enabled = true { didSet { defaults.set(!enabled, forKey: "disabled") } }
    @Published var swapped = false { didSet { defaults.set(swapped, forKey: "swapped") } }
    /// Variation du niveau pour une course complète du trackpad (1.25 = 125 %).
    @Published var sensitivity = 1.25 { didSet { defaults.set(sensitivity, forKey: "sensitivity") } }
    /// Largeur de la zone de départ, en part de la largeur du trackpad.
    @Published var edgeWidth = 0.05 { didSet { defaults.set(edgeWidth, forKey: "edgeWidth") } }
    /// Avancer et reculer dans les vidéos avec le bord du bas.
    @Published var video = true { didSet { defaults.set(!video, forKey: "noVideo") } }
    /// Nombre de pressions de flèche pour un balayage de toute la largeur.
    @Published var videoSteps = 10.0 { didSet { defaults.set(videoSteps, forKey: "videoBalance") } }
    /// Afficher la position dans la vidéo (YouTube).
    @Published var showPosition = true { didSet { defaults.set(!showPosition, forKey: "noPosition") } }
    @Published var showHUD = true { didSet { defaults.set(!showHUD, forKey: "hideHUD") } }
    @Published var hudPosition = HUDPosition.topRight {
        didSet { defaults.set(hudPosition.rawValue, forKey: "hudPosition") }
    }

    @Published private(set) var volume: Double? = nil
    @Published private(set) var brightness: Double? = nil
    @Published private(set) var keyboard: Double? = nil
    @Published private(set) var openAtLogin = false
    /// Accès Accessibilité accordé (nécessaire pour la vidéo seulement).
    @Published private(set) var canPressKeys = false
    @Published var tab = PanelTab.controls
    @Published var trackpadFound = false

    /// Fourni par l'application.
    var redetect: () -> Void = {}

    init() {
        enabled = !defaults.bool(forKey: "disabled")
        swapped = defaults.bool(forKey: "swapped")
        sensitivity = defaults.object(forKey: "sensitivity") as? Double ?? 1.25
        edgeWidth = defaults.object(forKey: "edgeWidth") as? Double ?? 0.05
        video = !defaults.bool(forKey: "noVideo")
        videoSteps = defaults.object(forKey: "videoBalance") as? Double ?? 10.0
        showPosition = !defaults.bool(forKey: "noPosition")
        showHUD = !defaults.bool(forKey: "hideHUD")
        hudPosition = (defaults.object(forKey: "hudPosition") as? Int)
            .flatMap(HUDPosition.init(rawValue:)) ?? .topRight
    }

    func level(_ kind: LevelKind) -> Double? {
        switch kind {
        case .volume: return volume
        case .brightness: return brightness
        case .keyboard: return keyboard
        }
    }

    /// Met à jour l'affichage, sans toucher au Mac.
    func record(_ kind: LevelKind, _ value: Double?) {
        switch kind {
        case .volume: volume = value
        case .brightness: brightness = value
        case .keyboard: keyboard = value
        }
    }

    /// Change le volume, la luminosité de l'écran ou celle du clavier.
    func setLevel(_ kind: LevelKind, to value: Double) {
        let ok: Bool
        switch kind {
        case .volume: ok = Volume.set(Float(value))
        case .brightness: ok = Brightness.set(Float(value))
        case .keyboard: ok = KeyboardLight.set(Float(value))
        }
        if ok { record(kind, value) }
    }

    /// Relit les valeurs actuelles du Mac.
    func refresh() {
        volume = Volume.get().map { Double($0) }
        brightness = Brightness.get().map { Double($0) }
        keyboard = KeyboardLight.get().map { Double($0) }
        openAtLogin = SMAppService.mainApp.status == .enabled
        canPressKeys = AXIsProcessTrusted()
    }

    /// Demande à macOS d'afficher sa fenêtre d'autorisation.
    func askForAccessibility() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        canPressKeys = AXIsProcessTrusted()
    }

    func openAccessibilitySettings() {
        let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }

    func setOpenAtLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on { try service.register() } else { try service.unregister() }
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            _ = NSAlert(error: error).runModal()
        }
        openAtLogin = service.status == .enabled
    }
}
