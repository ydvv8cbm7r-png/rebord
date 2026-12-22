import AppKit
import SwiftUI

/// Ce que l'affichage à l'écran montre en ce moment.
final class HUDModel: ObservableObject {
    @Published var kind = LevelKind.volume
    @Published var level: Double? = nil
}

struct HUDView: View {
    @ObservedObject var model: HUDModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: model.kind.symbol(for: model.level))
                .font(.system(size: 20, weight: .medium))
                .frame(width: 30)
            if let level = model.level {
                GeometryReader { space in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.2))
                        Capsule().fill(Color.primary)
                            .frame(width: space.size.width * CGFloat(level))
                    }
                }
                .frame(height: 6)
                Text(percent(level))
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .frame(width: 46, alignment: .trailing)
            } else {
                Text("\(model.kind.title) indisponible")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Petite fenêtre flottante, insensible aux clics, qui s'efface toute seule.
@MainActor
final class HUD: NSObject {
    private let model = HUDModel()
    private let size = NSSize(width: 260, height: 52)
    private lazy var panel: NSPanel = makePanel()

    func show(_ kind: LevelKind, level: Double?, atTop: Bool) {
        model.kind = kind
        model.level = level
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
        background.maskImage = roundedMask(radius: 16)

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
