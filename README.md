# Rebord

Mini-app pour le MacBook, avec son icône dans le Dock et dans la barre des menus :

- **bord droit** du trackpad, glisser vers le haut ou le bas : **volume** ;
- **bord gauche** : **luminosité** de l'écran intégré ;
- **bord du haut**, glisser à droite ou à gauche : **luminosité du clavier** ;
- **bord du bas**, glisser à droite ou à gauche : **avancer ou reculer** dans une vidéo.

Pendant le glissement, un affichage en verre, dans le style Liquid Glass d'Apple, apparaît à l'écran.

- **Réglage fin** : glisse doucement pour ajuster au pour cent près, vite pour toute la course.
- **Morceaux et onglets** : au choix sur n'importe quel bord. Un glissement change de morceau, ou fait défiler les onglets (Contrôle-Tab : Safari, Chrome, Finder…). Comme la vidéo, ces deux rôles demandent l'autorisation Accessibilité.
- **Côté doigt** : dans l'onglet Affichage, une jauge verticale contre le bord de l'écran, du côté où tu glisses.
- **Sous le doigt** : une petite butée à 0 et à 100 %, et un cran à chaque saut de la vidéo. À 0 et 100 %, la barre de la bulle s'étire comme un élastique.
- **Animations** : à chaque image de l'écran, soit 60 par seconde sur un MacBook Air et jusqu'à 120 sur un écran ProMotion.

Le réglage fin et les crans se coupent dans son panneau.

Un clic sur l'icône du Dock ouvre la fenêtre de l'app ; un clic sur celle de la barre des menus déroule le même contenu en panneau, **même par-dessus une app en plein écran**. Quatre onglets :

- **Contrôles** : un trackpad animé qui illustre chaque geste et suit ton doigt, avec les curseurs de volume, de luminosité et de clavier ;
- **Bords** : clique sur un bord du dessin et choisis ce qu'il règle (volume, lumière de l'écran, clavier, vidéo, morceaux, onglets ou rien), puis la largeur des bords, la sensibilité et les vibrations ;
- **Affichage** : la place de la bulle, l'encoche de Lucarne et le plein écran ;
- **Général** : l'ouverture au démarrage, l'icône du Dock et la détection du trackpad.

## Comme une vraie app

Rebord a sa fenêtre, ses menus (À propos, Réglages ⌘,, Fermer ⌘W, Quitter ⌘Q) et son icône dans le Dock. Pour l'y laisser en permanence : clic droit sur l'icône, **Options**, **Garder dans le Dock**. Pour un raccourci sur le Bureau : dans le dossier Applications, fais glisser Rebord sur le Bureau en maintenant ⌥ et ⌘. L'icône du Dock se masque dans son panneau.

En **plein écran** (vidéo, jeu), le volume se règle sans bulle à l'écran. Cela se coupe dans son panneau.

## Avec Lucarne

Quand [Lucarne](https://github.com/ydvv8cbm7r-png/lucarne) (0.5 ou plus) est ouverte, le volume, la luminosité, le clavier et la vidéo s'affichent **dans l'encoche** au lieu de la bulle de Rebord. La bulle revient quand l'encoche ne peut pas les montrer (Lucarne fermée ou ouverte en grand, plein écran). L'interrupteur « Dans l'encoche de Lucarne » est dans son panneau.

## Vidéo

Rebord appuie sur les flèches ← et → à ta place (10 sauts par balayage complet, réglable). Ça marche dans les lecteurs où ces flèches font avancer et reculer (YouTube, Netflix…), quand la vidéo est au premier plan. Le lecteur décide de la durée de chaque saut.

Sur YouTube, l'affichage montre aussi la position et la durée de la vidéo. Rebord lit pour cela la barre de lecture de la page avec l'autorisation Accessibilité. Dans Chrome et les navigateurs proches, il demande en plus au navigateur de décrire le contenu de ses pages, ce qui peut le ralentir un peu. Ce réglage se coupe dans son panneau.

macOS demande pour cela l'autorisation **Accessibilité** : bouton « Autoriser… » dans le panneau, puis active Rebord dans la liste. Après chaque mise à jour, il faut la redonner, car l'ancienne ne vaut plus : le script d'installation et le bouton « Autoriser… » l'effacent avant de la redemander.

## Batterie

Rebord dort tant qu'aucun doigt ne glisse depuis un bord du trackpad. Déplacer la souris, cliquer ou faire défiler une page ne le réveille pas : le tri se fait en amont, à l'arrivée des mesures. Le dessin du trackpad s'arrête dès que sa fenêtre passe derrière une autre app. Rien à régler.

## Installer

Il faut macOS 13 ou plus récent et les outils Apple (`xcode-select --install`).

    git clone https://github.com/ydvv8cbm7r-png/rebord.git ~/rebord
    bash ~/rebord/install.sh

## Mettre à jour

Quand une version plus récente est publiée, un **point bleu** apparaît sur l'icône de la barre des menus et sur la flèche du panneau. Rien ne s'installe sans ton clic.

Dans le panneau de Rebord, clique sur la flèche en haut à droite. L'app télécharge la dernière version de ce dépôt, la compile sur ton Mac, se remplace et redémarre ; compte une à deux minutes. En cas d'échec, l'ancienne version reste en place et le détail est dans `~/Library/Logs/Rebord-maj.log`.

## Désinstaller

Décoche « Ouvrir au démarrage », quitte Rebord (⌘Q), mets `Rebord.app` à la corbeille, puis retire Rebord de la liste Accessibilité.

## Vie privée

Aucune mesure d'audience, aucune mise à jour automatique. Deux appels réseau, vers GitHub : la lecture du numéro de la dernière version, toutes les trois heures environ et à l'ouverture du panneau (ce qui se coupe avec « Prévenir des mises à jour »), et le téléchargement quand tu cliques sur « Mettre à jour ». Le son, la luminosité de l'écran et celle du clavier ne demandent aucune autorisation. La vidéo demande l'accès Accessibilité, que le code utilise pour appuyer sur ← et → (ou sur les touches de morceau et d'onglet, si tu leur donnes un bord) et pour lire la barre de lecture de YouTube dans le navigateur au premier plan. Rien de ce qui est lu n'est enregistré ni envoyé sur Internet. Avec Lucarne, la valeur du réglage et la position dans la vidéo lui sont transmises par une annonce locale, que d'autres apps du Mac pourraient aussi entendre ; l'interrupteur « Dans l'encoche de Lucarne » la coupe. Seuls les réglages sont enregistrés.

## Limites

- Trackpad intégré uniquement : ni Magic Trackpad, ni Magic Mouse.
- La lecture du trackpad et les luminosités passent par des frameworks privés d'Apple (`MultitouchSupport`, `DisplayServices`, `CoreBrightness`). Une mise à jour de macOS peut les casser.
- Si le clavier ne réagit pas en plein jour, c'est la luminosité automatique du clavier : elle se coupe dans Réglages Système > Clavier.
- Le plein écran est repéré grâce à une fonction interne de macOS ; une future version de macOS pourrait la changer.
- Les touches volume du clavier affichent toujours l'indicateur de macOS : il n'appartient pas à Rebord.
- Certaines sorties audio, souvent en HDMI, n'ont pas de volume réglable : l'app affiche « indisponible ».

## Modifier

- Seuils du geste : en haut de `Sources/Gesture.swift`.
- Tests du geste : `bash test.sh`.
- Icône : dessin source dans `Resources/icon.svg`.
