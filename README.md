# Rebord

Mini-app pour la barre des menus du MacBook :

- glisser un doigt sur le **bord droit** du trackpad règle le **volume** ;
- glisser un doigt sur le **bord gauche** règle la **luminosité** de l'écran intégré.

Pendant le glissement, le niveau s'affiche à l'écran.

Un clic sur l'icône déroule le panneau :

- curseurs du volume et de la luminosité ;
- activer ou désactiver, inverser les côtés ;
- sensibilité et largeur du bord ;
- affichage à l'écran : oui ou non, en haut ou en bas ;
- ouvrir au démarrage.

## Mettre à jour

    git -C ~/rebord pull && bash ~/rebord/install.sh

## Installer

Il faut macOS 13 ou plus récent et les outils Apple (`xcode-select --install`). Dans le Terminal, tape `bash ` avec l'espace, glisse le fichier `install.sh` dans la fenêtre, puis appuie sur Entrée.

L'app est compilée sur ton Mac.

## Désinstaller

Décoche « Ouvrir au démarrage », quitte Rebord depuis son panneau, puis mets `Rebord.app` à la corbeille.

## Vie privée

Le code ne contient aucun appel réseau, aucune mesure d'audience et aucune mise à jour automatique. Il ne demande pas l'accès Accessibilité. Seuls les réglages du panneau sont enregistrés.

## Limites

- Trackpad intégré uniquement : ni Magic Trackpad, ni Magic Mouse.
- La lecture du trackpad et la luminosité passent par des frameworks privés d'Apple (`MultitouchSupport`, `DisplayServices`). Une mise à jour de macOS peut les casser.
- Certaines sorties audio, souvent en HDMI, n'ont pas de volume réglable : l'app affiche « indisponible ».

## Régler

- Sensibilité et largeur du bord : dans le panneau.
- Seuil de départ : en haut de `Sources/Gesture.swift`.
- Tests du geste : `bash test.sh`.
