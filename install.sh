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
# La mise à jour depuis l'app a déjà compilé.
if [ "${1:-}" != "--deja-compile" ]; then bash build.sh; fi
DEST=/Applications
if [ ! -w "$DEST" ]; then DEST="$HOME/Applications"; mkdir -p "$DEST"; fi
# -a est indispensable : le bouton « Mettre à jour » lance ce script depuis l'app, et
# sans lui pkill et pgrep ignorent les programmes dont ils descendent.
pkill -a -x Rebord 2>/dev/null || true
# Attend la fermeture de l'ancienne version avant d'ouvrir la nouvelle.
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -a -x Rebord >/dev/null || break; sleep 0.3; done
rm -rf "$DEST/Rebord.app"
cp -R build/Rebord.app "$DEST/"
touch "$DEST/Rebord.app"  # pour que le Finder relise l'icône
# Après une recompilation, l'ancienne autorisation Accessibilité de Rebord reste
# cochée mais ne vaut plus. On l'efface (Rebord uniquement) pour la redonner.
# L'app doit être en place, sinon macOS ne la retrouve pas et n'efface rien.
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -f "$DEST/Rebord.app" >/dev/null 2>&1 || true
if ! tccutil reset Accessibility local.rebord.app >/dev/null 2>&1; then
  echo "Attention : l'ancienne autorisation n'a pas pu être effacée."
  echo "Dans le panneau de Rebord, clique sur « Autoriser… » pour la redonner."
fi
open "$DEST/Rebord.app"
echo "Installé dans $DEST. Rebord est dans le Dock et dans la barre des menus."
echo "Pour le garder dans le Dock : clic droit sur son icône > Options > Garder dans le Dock."
echo "Pour la vidéo : dans sa fenêtre, clique sur « Autoriser… »."
