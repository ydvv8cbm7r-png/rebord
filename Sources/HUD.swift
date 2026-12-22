import AppKit
import SwiftUI

/// Ce que l'affichage à l'écran doit montrer.
enum HUDContent {
    case level(LevelKind, Double?)
    case video(Int)          // sauts : positifs = avance, négatifs = recul
    case needsPermission
}

final class HUDModel: ObservableObject {
    @Published var content = HUDContent.video(0)
}

struct HUDView: View {
    @ObservedObject var model: HUDModel

    var body: some View {
        HStack(spacing: 12) {
            IconTile(symbol: symbol, color: color, size: 36)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(detail)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.secondary)
                }
                if let value = barValue {
                    bar(value)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func bar(_ value: Double) -> some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.15))
                Capsule().fill(color).frame(width: space.size.width * CGFloat(value))
            }
        }
        .frame(height: 6)
    }

    private var barValue: Double? {
        if case let .level(_, value) = model.content { return value }
        return nil
    }

    private var title: String {
        switch model.content {
        case let .level(kind, _): return kind.title
        case let .video(count): return count < 0 ? "Recul" : "Avance"
        case .needsPermission: return "Vidéo bloquée"
        }
    }

    private var detail: String {
        switch model.content {
        case let .level(_, value): return value.map(percent) ?? "indisponible"
        case let .video(count): return (count < 0 ? "−" : "+") + "\(abs(count))"
        case .needsPermission: return "ouvre Rebord"
        }
    }

    private var symbol: String {
        switch model.content {
        case let .level(kind, value): return kind.symbol(for: value)
        case let .video(count): return count < 0 ? "backward.fill" : "forward.fill"
        case .needsPermission: return "lock.shield"
        }
    }

    private var color: Color {
        switch model.content {
        case let .level(kind, _): return kind.color
        case .video, .needsPermission: return videoColor
        }
    }
}

/// Petite fenêtre flottante, insensible aux clics, qui s'efface toute seule.
@MainActor
final class HUD: NSObject {
    private let model = HUDModel()
    private let size = NSSize(width: 270, height: 62)
    private lazy var panel: NSPanel = makePanel()

    func show(_ content: HUDContent, atTop: Bool) {
        model.content = content
        if let area = builtInScreen()?.visibleFrame {
            let y = atTop ? area.maxY - size.height - 12 : area.minY + 80
            panel.setFrameOrigin(NSPoint(x: area.midX - size.width / 2, y: y))
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            self.panel.animator().alphaValue = 1
        }
        panel.orderFrontRegardless()

        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(hide), object: nil)
        perform(#selector(hide), with: nil, afterDelay: 1.2, inModes: [.common])
    }

    @objc private func hide() {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            self.panel.animator().alphaValue = 0
        }
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        background.material = .hudWindow
        background.blendingMode = .behindWindow
        background.state = .active
        background.maskImage = roundedMask(radius: 20)

        let content = NSHostingView(rootView: HUDView(model: model))
        content.frame = background.bounds
        content.autoresizingMask = [.width, .height]
        background.addSubview(content)
        panel.contentView = background
        return panel
    }

    /// Masque aux coins arrondis pour le fond flou.
    private func roundedMask(radius: CGFloat) -> NSImage {
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }

    private func builtInScreen() -> NSScreen? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let builtIn = NSScreen.screens.first { screen in
            guard let number = screen.deviceDescription[key] as? NSNumber else { return false }
            return CGDisplayIsBuiltin(number.uint32Value) != 0
        }
        return builtIn ?? NSScreen.main
    }
}
