/// Quel côté du trackpad est utilisé.
enum Edge { case left, right }

/// Un doigt posé, en coordonnées 0...1 (0,0 = coin en bas à gauche).
struct Finger {
    let id: Int32
    let x: Float
    let y: Float
}

/// Reconnaît un glissement vertical à un doigt qui COMMENCE sur un bord.
/// Aucune dépendance à macOS : ce fichier est testé seul.
struct EdgeGesture {
    var edgeWidth: Float = 0.05            // le doigt doit se poser dans cette bande (réglable)
    static let maxDrift: Float = 0.15      // au-delà, ce n'est plus le bord
    static let startDistance: Float = 0.03 // évite les déclenchements par simple contact

    private enum State {
        case idle
        case armed(edge: Edge, id: Int32, startY: Float)
        case sliding(edge: Edge, id: Int32, lastY: Float)
        case ignored // jusqu'à ce que tous les doigts soient levés
    }
    private var state = State.idle

    var isSliding: Bool {
        if case .sliding = state { return true }
        return false
    }

    mutating func reset() { state = .idle }

    /// Renvoie le déplacement vertical depuis l'image précédente, ou nil.
    mutating func update(_ fingers: [Finger]) -> (edge: Edge, delta: Float)? {
        guard let f = fingers.first else { state = .idle; return nil }
        guard fingers.count == 1 else { state = .ignored; return nil }

        switch state {
        case .idle:
            if f.x <= edgeWidth {
                state = .armed(edge: .left, id: f.id, startY: f.y)
            } else if f.x >= 1 - edgeWidth {
                state = .armed(edge: .right, id: f.id, startY: f.y)
            } else {
                state = .ignored
            }
            return nil

        case let .armed(edge, id, startY):
            guard id == f.id, Self.isNear(edge, f.x) else { state = .ignored; return nil }
            if abs(f.y - startY) >= Self.startDistance {
                state = .sliding(edge: edge, id: id, lastY: f.y)
            }
            return nil

        case let .sliding(edge, id, lastY):
            guard id == f.id, Self.isNear(edge, f.x) else { state = .ignored; return nil }
            state = .sliding(edge: edge, id: id, lastY: f.y)
            return (edge, f.y - lastY)

        case .ignored:
            return nil
        }
    }

    private static func isNear(_ edge: Edge, _ x: Float) -> Bool {
        edge == .left ? x <= maxDrift : x >= 1 - maxDrift
    }
}
