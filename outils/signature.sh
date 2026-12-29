#!/bin/bash
# Lancé par GitHub Actions : prépare la clé qui signe l'app Android.
# Le secret SIGNATURE contient « mot de passe:clé en base64 ». Rien n'est affiché dans le journal.
set -e
if [ -z "$SIGNATURE" ]; then echo "Il manque le secret BUBU_SIGNATURE dans les réglages du dépôt."; exit 1; fi
echo "::add-mask::${SIGNATURE%%:*}"
printf '%s' "${SIGNATURE#*:}" | base64 -d > "$RUNNER_TEMP/bubu.jks"
{ echo "BUBU_CLE=$RUNNER_TEMP/bubu.jks"; echo "BUBU_MOT_DE_PASSE=${SIGNATURE%%:*}"; } >> "$GITHUB_ENV"
