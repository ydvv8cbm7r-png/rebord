import Foundation
// Tests de la détection du geste : ./test.sh
func f(_ x: Float, _ y: Float, id: Int32 = 1) -> [Finger] { [Finger(id: id, x: x, y: y)] }

/// Joue une suite d'images et renvoie le déplacement total et le bord.
func play(_ frames: [[Finger]], width: Float = 0.05, bottom: Bool = true,
          top: Bool = true) -> (Float, TrackpadEdge?) {
    var g = EdgeGesture(), total: Float = 0, edge: TrackpadEdge?
    g.edgeWidth = width
    if !bottom { g.enabled.remove(.bottom) }
    if !top { g.enabled.remove(.top) }
    for frame in frames { if let m = g.update(frame) { total += m.delta; edge = m.edge } }
    return (total, edge)
}

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "OK    \(name)" : "ÉCHEC \(name)")
    if !ok { failures += 1 }
}

// Nouvelle version.
check("0.10 passe après 0.9", Release.isNewer("0.10.0", than: "0.9.2") && !Release.isNewer("0.9.2", than: "0.10.0"))
check("même version, pas de point", !Release.isNewer("0.8.1", than: "0.8.1") && !Release.isNewer("0.8", than: "0.8.0"))
check("numéro illisible ignoré", !Release.isNewer("", than: "0.8.1") && !Release.isNewer("1.x", than: "0.8.1") && !Release.isNewer("1.0", than: ""))
check("numéro lu dans un Info.plist", Release.version(inPlist: Data("<plist version=\"1.0\"><dict><key>CFBundleShortVersionString</key><string>1.2.3</string></dict></plist>".utf8)) == "1.2.3")
check("page d'erreur ignorée", Release.version(inPlist: Data("404: Not Found".utf8)) == nil)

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
let forward = play([f(0.3, 0.02), f(0.4, 0.02), f(0.6, 0.03)])
check("bas vers la droite", forward.1 == .bottom && abs(forward.0 - 0.3) < 0.001)
let backward = play([f(0.7, 0.02), f(0.6, 0.02), f(0.4, 0.02)])
check("bas vers la gauche", backward.1 == .bottom && abs(backward.0 + 0.3) < 0.001)
check("curseur qui remonte depuis le bas ignoré",
      play([f(0.5, 0.02), f(0.5, 0.15), f(0.6, 0.15), f(0.8, 0.15)]).1 == nil)
check("coin, mouvement vertical : côté", play([f(0.98, 0.02), f(0.98, 0.1), f(0.98, 0.3)]).1 == .right)
check("coin, mouvement horizontal : bas", play([f(0.98, 0.02), f(0.9, 0.02), f(0.8, 0.02)]).1 == .bottom)
check("vidéo désactivée : bas ignoré",
      play([f(0.3, 0.02), f(0.5, 0.02), f(0.7, 0.02)], bottom: false).1 == nil)
let brighter = play([f(0.3, 0.98), f(0.4, 0.98), f(0.6, 0.97)])
check("haut vers la droite", brighter.1 == .top && abs(brighter.0 - 0.3) < 0.001)
let dimmer = play([f(0.7, 0.98), f(0.6, 0.98), f(0.4, 0.98)])
check("haut vers la gauche", dimmer.1 == .top && abs(dimmer.0 + 0.3) < 0.001)
check("curseur qui descend depuis le haut ignoré",
      play([f(0.5, 0.98), f(0.5, 0.85), f(0.6, 0.85), f(0.8, 0.85)]).1 == nil)
check("coin du haut, mouvement vertical : côté",
      play([f(0.98, 0.98), f(0.98, 0.9), f(0.98, 0.7)]).1 == .right)
check("coin du haut, mouvement horizontal : haut",
      play([f(0.98, 0.98), f(0.9, 0.98), f(0.8, 0.98)]).1 == .top)
check("clavier désactivé : haut ignoré",
      play([f(0.3, 0.98), f(0.5, 0.98), f(0.7, 0.98)], top: false).1 == nil)

// Le tri : l'app n'est réveillée que pour un vrai glissement sur un bord.
func wakes(_ frames: [[Finger]], _ prepare: (inout TouchGate) -> Void = { _ in }) -> [TouchNews] {
    var gate = TouchGate()
    prepare(&gate)
    return frames.compactMap { gate.read($0.first, count: $0.count) }
}
let mouse = (0..<200).map { f(0.5 + 0.3 * Float($0) / 200, 0.4) } + [[]]
check("déplacer la souris ne réveille pas l'app", wakes(mouse).isEmpty)
check("faire défiler à deux doigts non plus", wakes((0..<100).map { f(0.4, 0.4 + Float($0) / 300) + f(0.6, 0.4, id: 2) } + [[]]).isEmpty)
check("la souris qui part d'un bord et s'en éloigne non plus", wakes([f(0.98, 0.5), f(0.9, 0.5), f(0.6, 0.5), f(0.3, 0.5), []]).isEmpty)
check("un doigt posé sur un bord sans glisser non plus", wakes([f(0.98, 0.5), f(0.98, 0.505), f(0.98, 0.5), []]).isEmpty)
let slide = wakes([f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.5), f(0.98, 0.6), [], [], []])
check("un glissement passe, du départ au lever", slide.count == 4 && slide.map { $0.edge == .right } == [true, true, true, false])
check("sans rien perdre du mouvement", abs(slide.compactMap(\.delta).reduce(0, +) - 0.3) < 0.001)
check("un deuxième doigt termine le glissement", wakes([f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.4) + f(0.5, 0.5, id: 2), f(0.98, 0.5)]).map { $0.edge == nil } == [false, true])
check("panneau ouvert, tout passe", wakes(mouse) { $0.watched = true }.count == mouse.count)
check("en pause, rien ne passe", wakes([f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.5), []]) { $0.active = false }.isEmpty)
check("un bord sans rôle ne réveille pas l'app", wakes([f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.5), []]) { $0.gesture.enabled = [.left] }.isEmpty)
// Mis en pause en plein geste : le glissement se termine proprement.
var paused = TouchGate()
_ = paused.read(f(0.98, 0.2).first, count: 1); _ = paused.read(f(0.98, 0.3).first, count: 1)
paused.active = false
let closing = paused.read(f(0.98, 0.4).first, count: 1)
check("mis en pause en plein geste, il se termine", closing != nil && closing?.edge == nil && paused.read(f(0.98, 0.5).first, count: 1) == nil)
var counter = StepCounter()
let first = counter.add(0.05, step: 0.1)
let second = counter.add(0.07, step: 0.1)
let third = counter.add(-0.25, step: 0.1)
var shot = OneShot()
check("un seul morceau par glissement", shot.add(0.08, reach: 0.12) == 0 && shot.add(0.08, reach: 0.12) == 1 && shot.add(0.5, reach: 0.12) == 0)
var back = OneShot()
check("morceau précédent", back.add(-0.2, reach: 0.12) == -1)
check("crans de la vidéo", first == 0 && second == 1 && third == -2)
check("horloge : minutes", clock(65) == "1:05")
check("horloge : heures", clock(3723) == "1:02:03")
check("horloge : négatif", clock(-3) == "0:00")
let spoken = videoTimes(in: "1 Minutes 5 Seconds of 10 Minutes 3 Seconds")
check("texte : position", spoken?.current == 65)
check("texte : durée", spoken?.duration == 603)
check("texte incomplet refusé", videoTimes(in: "5 Seconds of 10 Minutes 3 Seconds") == nil)
// Les butées à 0 et 100 %.
var stop = EdgeStop()
let reached = stop.apply(0.95, 0.1)
check("butée touchée à 100 %", reached.value == 1 && reached.hit)
check("une seule fois tant qu'on pousse", !stop.apply(1, 0.1).hit && stop.stretch > 0 && stop.stretch < 1)
let returned = stop.apply(1, -0.2)
check("au retour, la barre repart aussitôt", abs(returned.value - 0.8) < 0.001 && stop.over == 0 && stop.stretch == 0)
check("butée touchée à 0 %", stop.apply(0.05, -0.1).hit && stop.stretch < 0)
var inner = EdgeStop()
check("pas de butée au milieu", !inner.apply(0.5, 0.1).hit)

// Doigt lent, réglage fin ; le même à 60 et à 120 mesures par seconde.
func gain(speed: Float, rate: Float) -> Float {
    var fine = FineTouch(), last: Float = 0
    for _ in 0..<30 { last = fine.gain(speed / rate, elapsed: 1 / rate) }
    return last
}
check("doigt lent : réglage fin", abs(gain(speed: 0.05, rate: 120) - FineTouch.finest) < 0.001)
check("doigt rapide : toute la course", gain(speed: 1.2, rate: 120) == 1)
check("entre les deux : progressif", gain(speed: 0.3, rate: 120) > FineTouch.finest && gain(speed: 0.3, rate: 120) < 1)
check("même réglage quelle que soit la cadence", abs(gain(speed: 0.3, rate: 60) - gain(speed: 0.3, rate: 120)) < 0.01)
// Le rôle de chaque bord.
var free = EdgeGesture()
free.enabled = [.left, .top, .bottom]
var used = false
for frame in [f(0.98, 0.2), f(0.98, 0.3), f(0.98, 0.5), f(0.98, 0.7)] { if free.update(frame) != nil { used = true } }
check("un bord sans rôle est ignoré", !used)
let before = EdgeAction.restore(nil, swapped: true, keyboard: false, video: true)
check("anciens réglages repris", before == [.right: .brightness, .left: .volume, .top: EdgeAction.none, .bottom: .video])
check("première ouverture : bords d'origine", EdgeAction.restore(nil, swapped: false, keyboard: true, video: true) == EdgeAction.usual)
check("choix enregistrés relus", EdgeAction.restore(["right": "video", "top": "inconnu"], swapped: true, keyboard: true, video: true)
      == [.right: .video, .left: .brightness, .top: .keyboard, .bottom: .video])
if failures > 0 { fatalError("\(failures) test(s) en échec") }
