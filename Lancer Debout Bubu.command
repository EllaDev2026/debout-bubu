#!/bin/bash
# Double-clic : lance l'app et l'ouvre dans Chrome. Fermer cette fenêtre arrête l'app.
cd "$(dirname "$0")" || exit 1
export PATH="$HOME/.nodejs/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
if curl -s -o /dev/null http://localhost:8099/; then echo "Debout Bubu tourne déjà."; open -a "Google Chrome" http://localhost:8099/; exit 0; fi
( sleep 1; open -a "Google Chrome" http://localhost:8099/ ) &
echo "Debout Bubu est lancé. Garde cette fenêtre ouverte."
node outils/serveur.js
