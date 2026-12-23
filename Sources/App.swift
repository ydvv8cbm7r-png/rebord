import AppKit
import ApplicationServices
import SwiftUI

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        // NSApplication ne retient pas son délégué : on le garde en vie.
        withExtendedLifetime(delegate) { app.run() }
    }

    private let trackpad = Trackpad()
    private let live = LiveTouch()
    private let reader = VideoReader()
    private lazy var model = AppModel()
    private lazy var hud = HUD()
    private lazy var popover = NSPopover()
    private var item: NSStatusItem!
    private var gesture = EdgeGesture()
    private var level: Float?          // niveau suivi pendant le glissement
    private var steps = StepCounter()  // crans de la vidéo
    private var jumps = 0              // sauts faits dans le même sens
    private var lastJumps = 0          // gardé pour la relecture après le geste
    private var videoPosition: VideoPosition?  // position connue pendant le glissement
    private var reading = false
    private var readAgain = false
    private var testStep = 0
    private var pointer: CGPoint?      // position du curseur à maintenir

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left",
                                     accessibilityDescription: "Rebord")
        item.button?.imagePosition = .imageLeading
        item.button?.target = self
        item.button?.action = #selector(togglePanel)

        let content = NSHostingController(rootView: PanelView(model: model, live: live))
        content.sizingOptions = .preferredContentSize
        popover.contentViewController = content
        popover.behavior = .transient // se ferme quand on clique ailleurs
        popover.delegate = self

        model.redetect = { [weak self] in self?.restartTrackpad() }
        Trackpad.onFrame = { [weak self] fingers in self?.handle(fingers) }
        restartTrackpad()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(restartTrackpad),
            name: NSWorkspace.didWakeNotification, object: nil)
        if ProcessInfo.processInfo.environment["REBORD_SELFTEST"] != nil { selfTest() }
    }

    /// Essai automatique lancé par GitHub : affiche chaque écran, puis quitte.
    @objc private func selfTest() {
        if testStep == 0 { setvbuf(stdout, nil, _IONBF, 0) }  // lisible même si l'essai bloque
        testStep += 1
        print("SONDE étape \(testStep)")
        let sample = VideoPosition(current: 65, duration: 600)
        switch testStep {
        case 1:
            _ = KeyboardLight.get()
            print("SONDE clavier : " + KeyboardLight.describe())
            let symbols = ["light.min", "light.max", "keyboard", "goforward", "gobackward", "lock.shield"]
            let missing = symbols.filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }
            print("SONDE symboles absents : " + (missing.isEmpty ? "aucun" : missing.joined(separator: ", ")))
            AppModel.forgetAccessibility { code in print("SONDE effacement depuis l'app : code \(code)") }
            hud.show(.level(.keyboard, 0.4), at: .topRight); togglePanel()
        case 2: hud.show(.video(jumps: -2, position: sample), at: .top)
        case 3: hud.show(.video(jumps: 2, position: nil), at: .bottom); model.tab = .settings
        case 4: hud.show(.needsPermission, at: .topRight)
        default: NSApp.terminate(nil); return
        }
        perform(#selector(selfTest), with: nil, afterDelay: 0.7)
    }

    func applicationWillTerminate(_ notification: Notification) { trackpad.stop() }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = item.button else { return }
        model.refresh()
        live.panelOpen = true
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func popoverDidClose(_ notification: Notification) {
        live.panelOpen = false
        live.finger = nil
        live.edge = nil
    }

    @objc private func restartTrackpad() {
        gesture.reset()
        endSlide()
        model.trackpadFound = trackpad.start()
    }

    // MARK: Glissement

    private func handle(_ fingers: [Finger]) {
        defer { mirror(fingers) }
        guard model.enabled else {
            gesture.reset()
            endSlide()
            return
        }
        gesture.edgeWidth = Float(model.edgeWidth)
        gesture.bottomEnabled = model.video
        gesture.topEnabled = model.keyboardEdge
        let update = gesture.update(fingers)
        guard gesture.isSliding else { endSlide(); return }

        // Maintient le curseur en place pendant le glissement.
        if pointer == nil { pointer = CGEvent(source: nil)?.location }
        if let pointer = pointer { CGWarpMouseCursorPosition(pointer) }

        guard let move = update else { return }
        if move.edge == .bottom {
            scrub(move.delta)
        } else {
            adjust(move.edge, move.delta)
        }
    }

    /// Côtés : volume ou luminosité. Haut : clavier.
    private func adjust(_ edge: TrackpadEdge, _ delta: Float) {
        let side: LevelKind = (edge == .right) != model.swapped ? .volume : .brightness
        let kind: LevelKind = edge == .top ? .keyboard : side
        lastJumps = 0  // une lecture vidéo en retard ne doit pas masquer ce niveau
        if level == nil { level = kind.read() }
        guard let current = level else { show(.level(kind, nil)); return }

        let next = min(1, max(0, current + delta * Float(model.sensitivity)))
        level = next
        let ok = next == current || kind.write(next)
        let value: Double? = ok ? Double(next) : nil
        model.record(kind, value)
        show(.level(kind, value))
    }

    /// Bas : avancer ou reculer dans la vidéo.
    private func scrub(_ delta: Float) {
        let count = steps.add(delta, step: 1 / Float(model.videoSteps))
        guard count != 0 else { return }
        guard AXIsProcessTrusted() else { show(.needsPermission); return }
        ArrowKeys.press(forward: count > 0, times: abs(count))
        if jumps != 0 && (jumps > 0) != (count > 0) { jumps = 0 }
        jumps += count
        lastJumps = jumps

        // YouTube saute de 5 s par flèche : l'affichage avance sans attendre la relecture.
        if var known = videoPosition {
            known.current = min(known.duration, max(0, known.current + Double(count) * 5))
            videoPosition = known
        }
        show(.video(jumps: jumps, position: videoPosition))
        if model.showPosition && model.showHUD { schedulePositionRead() }
    }

    /// Relit la position un instant après les flèches, une lecture à la fois.
    private func schedulePositionRead() {
        guard !reading else { readAgain = true; return }
        reading = true
        perform(#selector(readPosition), with: nil, afterDelay: 0.2, inModes: [.common])
    }

    @objc private func readPosition() {
        reader.read { [weak self] found in self?.positionRead(found) }
    }

    private func positionRead(_ found: VideoPosition?) {
        reading = false
        if let found = found {
            if jumps != 0 { videoPosition = found }
            if lastJumps != 0 { show(.video(jumps: lastJumps, position: found)) }
        }
        if readAgain {
            readAgain = false
            schedulePositionRead()
        }
    }

    private func endSlide() {
        level = nil
        pointer = nil
        steps = StepCounter()
        jumps = 0
        videoPosition = nil
    }

    /// Reproduit le doigt sur le dessin du panneau, s'il est ouvert.
    private func mirror(_ fingers: [Finger]) {
        guard live.panelOpen else { return }
        live.finger = fingers.first.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }
        live.edge = gesture.activeEdge
    }

    private func show(_ content: HUDContent) {
        if model.showHUD {
            hud.show(content, at: model.hudPosition)
            return
        }
        // Sans affichage à l'écran, le niveau apparaît à côté de l'icône.
        guard case let .level(kind, value) = content else { return }
        item.button?.title = " \(kind.title) \(value.map(percent) ?? "indisponible")"
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(clearTitle), object: nil)
        perform(#selector(clearTitle), with: nil, afterDelay: 1.2, inModes: [.common])
    }

    @objc private func clearTitle() { item.button?.title = "" }
}
