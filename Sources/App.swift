import AppKit
import SwiftUI

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        // NSApplication ne retient pas son délégué : on le garde en vie.
        withExtendedLifetime(delegate) { app.run() }
    }

    private let trackpad = Trackpad()
    private lazy var model = AppModel()
    private lazy var hud = HUD()
    private lazy var popover = NSPopover()
    private var item: NSStatusItem!
    private var gesture = EdgeGesture()
    private var level: Float?          // niveau suivi pendant le glissement
    private var pointer: CGPoint?      // position du curseur à maintenir

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left",
                                     accessibilityDescription: "Rebord")
        item.button?.imagePosition = .imageLeading
        item.button?.target = self
        item.button?.action = #selector(togglePanel)

        let content = NSHostingController(rootView: PanelView(model: model))
        content.sizingOptions = .preferredContentSize
        popover.contentViewController = content
        popover.behavior = .transient // se ferme quand on clique ailleurs

        model.redetect = { [weak self] in self?.restartTrackpad() }
        Trackpad.onFrame = { [weak self] fingers in self?.handle(fingers) }
        restartTrackpad()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(restartTrackpad),
            name: NSWorkspace.didWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) { trackpad.stop() }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = item.button else { return }
        model.refresh()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    @objc private func restartTrackpad() {
        gesture.reset()
        endSlide()
        model.trackpadFound = trackpad.start()
    }

    // MARK: Glissement

    private func handle(_ fingers: [Finger]) {
        guard model.enabled else {
            gesture.reset()
            endSlide()
            return
        }
        gesture.edgeWidth = Float(model.edgeWidth)
        let update = gesture.update(fingers)
        guard gesture.isSliding else { endSlide(); return }

        // Maintient le curseur en place pendant le glissement.
        if pointer == nil { pointer = CGEvent(source: nil)?.location }
        if let pointer = pointer { CGWarpMouseCursorPosition(pointer) }

        guard let move = update else { return }
        let kind: LevelKind = (move.edge == .right) != model.swapped ? .volume : .brightness
        if level == nil { level = kind == .volume ? Volume.get() : Brightness.get() }
        guard let current = level else { show(kind, nil); return }

        let next = min(1, max(0, current + move.delta * Float(model.sensitivity)))
        level = next
        let ok = next == current || (kind == .volume ? Volume.set(next) : Brightness.set(next))
        let value: Double? = ok ? Double(next) : nil
        model.record(kind, value)
        show(kind, value)
    }

    private func endSlide() {
        level = nil
        pointer = nil
    }

    private func show(_ kind: LevelKind, _ value: Double?) {
        if model.showHUD {
            hud.show(kind, level: value, atTop: model.hudAtTop)
            return
        }
        // Sans affichage à l'écran, le niveau apparaît à côté de l'icône.
        item.button?.title = " \(kind.title) \(value.map(percent) ?? "indisponible")"
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(clearTitle), object: nil)
        perform(#selector(clearTitle), with: nil, afterDelay: 1.2, inModes: [.common])
    }

    @objc private func clearTitle() { item.button?.title = "" }
}
