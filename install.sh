#!/bin/bash
# Compile Rebord sur ce Mac puis l'installe dans Applications.
set -euo pipefail
cd "$(dirname "$0")"
if [ "$(uname)" != "Darwin" ]; then echo "Ce script est prévu pour macOS."; exit 1; fi
if [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 13 ]; then
  echo "Il faut macOS 13 ou plus récent."; exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Il manque les outils Apple. Lance : xcode-select --install"
  echo "Puis relance ce script une fois l'installation finie."
  exit 1
fi
bash build.sh
DEST=/Applications
if [ ! -w "$DEST" ]; then DEST="$HOME/Applications"; mkdir -p "$DEST"; fi
pkill -x Rebord 2>/dev/null || true
# Attend la fermeture de l'ancienne version avant d'ouvrir la nouvelle.
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Rebord >/dev/null || break; sleep 0.3; done
rm -rf "$DEST/Rebord.app"
# Après une recompilation, l'ancienne autorisation Accessibilité de Rebord ne
# vaut plus. On l'efface (Rebord uniquement) pour pouvoir la redonner proprement.
tccutil reset Accessibility local.rebord.app >/dev/null 2>&1 || true
cp -R build/Rebord.app "$DEST/"
touch "$DEST/Rebord.app"  # pour que le Finder relise l'icône
open "$DEST/Rebord.app"
echo "Installé dans $DEST. L'icône est dans la barre des menus."
echo "Pour la vidéo : ouvre le panneau puis clique sur « Autoriser… »."
