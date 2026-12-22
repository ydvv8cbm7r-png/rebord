# Rebord

Mini-app pour la barre des menus du MacBook :

- glisser un doigt sur le **bord droit** du trackpad règle le **volume** ;
- glisser un doigt sur le **bord gauche** règle la **luminosité** de l'écran intégré.

Le niveau s'affiche à côté de l'icône. Le menu permet de désactiver l'app, d'inverser les côtés et de l'ouvrir au démarrage.

## Installer

Il faut macOS 13 ou plus récent et les outils Apple (`xcode-select --install`). Dans le Terminal, tape `bash ` avec l'espace, glisse le fichier `install.sh` dans la fenêtre, puis appuie sur Entrée.

L'app est compilée sur ton Mac.

## Désinstaller

Décoche « Ouvrir au démarrage », quitte Rebord depuis son menu, puis mets `Rebord.app` à la corbeille.

## Vie privée

Le code ne contient aucun appel réseau, aucune mesure d'audience et aucune mise à jour automatique. Il ne demande pas l'accès Accessibilité. Seules les préférences du menu sont enregistrées.

## Limites

- Trackpad intégré uniquement : ni Magic Trackpad, ni Magic Mouse.
- La lecture du trackpad et la luminosité passent par des frameworks privés d'Apple (`MultitouchSupport`, `DisplayServices`). Une mise à jour de macOS peut les casser.
- Certaines sorties audio, souvent en HDMI, n'ont pas de volume réglable : l'app affiche « indisponible ».

## Régler

- Largeur du bord et seuil de départ : en haut de `Sources/Gesture.swift`.
- Sensibilité : `sensitivity` dans `Sources/main.swift`.
- Tests du geste : `bash test.sh`.
