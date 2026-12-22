import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// Une course complète du trackpad change le niveau de 125 %.
    private let sensitivity: Float = 1.25

    private let trackpad = Trackpad()
    private let defaults = UserDefaults.standard
    private var item: NSStatusItem!
    private var gesture = EdgeGesture()
    private var level: Float?          // niveau suivi pendant le glissement
    private var pointer: CGPoint?      // position du curseur à maintenir
    private var trackpadFound = false
    private var hideLabel: DispatchWorkItem?

    private var enabled: Bool {
        get { !defaults.bool(forKey: "disabled") }
        set { defaults.set(!newValue, forKey: "disabled") }
    }
    private var swapped: Bool {
        get { defaults.bool(forKey: "swapped") }
        set { defaults.set(newValue, forKey: "swapped") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left",
                                     accessibilityDescription: "Rebord")
        item.button?.imagePosition = .imageLeading
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu

        Trackpad.onFrame = { [weak self] fingers in self?.handle(fingers) }
        restartTrackpad()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(restartTrackpad),
            name: NSWorkspace.didWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) { trackpad.stop() }

    @objc private func restartTrackpad() {
        gesture.reset()
        endSlide()
        trackpadFound = trackpad.start()
    }

    // MARK: Glissement

    private func handle(_ fingers: [Finger]) {
        guard enabled else { return }
        let update = gesture.update(fingers)
        guard gesture.isSliding else { endSlide(); return }

        // Maintient le curseur en place pendant le glissement.
        if pointer == nil { pointer = CGEvent(source: nil)?.location }
        if let pointer = pointer { CGWarpMouseCursorPosition(pointer) }

        guard let move = update else { return }
        let isVolume = (move.edge == .right) != swapped
        if level == nil { level = isVolume ? Volume.get() : Brightness.get() }
        guard let current = level else { show("indisponible"); return }

        let next = min(1, max(0, current + move.delta * sensitivity))
        level = next
        let ok = next == current || (isVolume ? Volume.set(next) : Brightness.set(next))
        show(ok ? "\(isVolume ? "Volume" : "Luminosité") \(Int((next * 100).rounded())) %"
                : "indisponible")
    }

    private func endSlide() {
        level = nil
        pointer = nil
    }

    private func show(_ text: String) {
        item.button?.title = " " + text
        hideLabel?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.item.button?.title = "" }
        hideLabel = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !trackpadFound {
            menu.addItem(withTitle: "Aucun trackpad intégré détecté", action: nil, keyEquivalent: "")
            menu.addItem(.separator())
        }
        add("Activé", #selector(toggleEnabled), on: enabled, to: menu)
        add("Inverser les côtés", #selector(toggleSwap), on: swapped, to: menu)
        add("Ouvrir au démarrage", #selector(toggleLogin),
            on: SMAppService.mainApp.status == .enabled, to: menu)
        menu.addItem(.separator())
        add("Redétecter le trackpad", #selector(restartTrackpad), on: false, to: menu)
        menu.addItem(withTitle: "Quitter Rebord",
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    private func add(_ title: String, _ action: Selector, on: Bool, to menu: NSMenu) {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.state = on ? .on : .off
        menu.addItem(entry)
    }

    @objc private func toggleEnabled() {
        enabled.toggle()
        gesture.reset()
        endSlide()
    }

    @objc private func toggleSwap() { swapped.toggle() }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
