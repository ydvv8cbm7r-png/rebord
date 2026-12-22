// Tests de la détection du geste : ./test.sh
func f(_ x: Float, _ y: Float, id: Int32 = 1) -> [Finger] { [Finger(id: id, x: x, y: y)] }

/// Joue une suite d'images et renvoie le déplacement total et le bord.
func play(_ frames: [[Finger]], width: Float = 0.05) -> (Float, Edge?) {
    var g = EdgeGesture(), total: Float = 0, edge: Edge?
    g.edgeWidth = width
    for frame in frames { if let m = g.update(frame) { total += m.delta; edge = m.edge } }
    return (total, edge)
}

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "OK    \(name)" : "ÉCHEC \(name)")
    if !ok { failures += 1 }
}

let up = play([f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.5)])
check("bord droit vers le haut", up.1 == .right && abs(up.0 - 0.2) < 0.001)
let down = play([f(0.02, 0.8), f(0.02, 0.7), f(0.02, 0.5)])
check("bord gauche vers le bas", down.1 == .left && abs(down.0 + 0.2) < 0.001)
check("départ au centre ignoré", play([f(0.5, 0.2), f(0.98, 0.3), f(0.98, 0.6)]).1 == nil)
check("simple contact ignoré", play([f(0.98, 0.5), f(0.98, 0.51), f(0.98, 0.52)]).1 == nil)
check("deux doigts ignorés",
      play([f(0.98, 0.2) + f(0.9, 0.2, id: 2), f(0.98, 0.4), f(0.98, 0.6)]).1 == nil)
check("sortie du bord annule", play([f(0.98, 0.2), f(0.5, 0.4), f(0.98, 0.6)]).1 == nil)
check("nouveau geste après lever",
      play([f(0.5, 0.5), [], f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.4)]).1 == .right)
let inside = [f(0.92, 0.2), f(0.92, 0.3), f(0.92, 0.4)]
check("bord étroit : départ à 8 % ignoré", play(inside).1 == nil)
check("bord élargi : départ à 8 % accepté", play(inside, width: 0.1).1 == .right)
if failures > 0 { fatalError("\(failures) test(s) en échec") }
