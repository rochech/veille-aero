#!/usr/bin/env bash
# Demande à FreshRSS d'actualiser le seul flux Veille aéro, une fois que
# GitHub Pages sert bien la nouvelle version de veille.xml.
#
# Variables attendues :
#   FRESHRSS_URL      adresse de FreshRSS (ex. https://exemple.net/freshrss/p)
#   FRESHRSS_USER     identifiant FreshRSS
#   FRESHRSS_TOKEN    jeton FreshRSS (Configuration > Profil)
#   FRESHRSS_FEED_ID  numéro du flux dans FreshRSS
#   FLUX_PUBLIC       adresse publique de veille.xml
#   FLUX_LOCAL        fichier veille.xml du commit publié
#   ATTENTE_MAX       secondes d'attente max de la mise en ligne (défaut 600)
#   PAUSE             secondes entre deux vérifications (défaut 15)
set -euo pipefail

for v in FRESHRSS_URL FRESHRSS_USER FRESHRSS_TOKEN FRESHRSS_FEED_ID FLUX_PUBLIC FLUX_LOCAL; do
  if [ -z "${!v:-}" ]; then
    echo "::error::Variable manquante : $v" >&2
    exit 2
  fi
done
case "$FRESHRSS_FEED_ID" in
  ''|*[!0-9]*) echo "::error::FRESHRSS_FEED_ID doit être un nombre" >&2; exit 2 ;;
esac

attente_max="${ATTENTE_MAX:-600}"
pause="${PAUSE:-15}"
attendu="$(sha256sum "$FLUX_LOCAL" | cut -d' ' -f1)"

# 1. Attendre que GitHub Pages serve le fichier publié (déploiement + cache).
debut=$SECONDS
while :; do
  servi="$(curl -fsS --max-time 30 -H 'Cache-Control: no-cache' "$FLUX_PUBLIC?v=$attendu" | sha256sum | cut -d' ' -f1 || true)"
  if [ "$servi" = "$attendu" ]; then
    echo "veille.xml en ligne (sha256 $attendu)."
    break
  fi
  if (( SECONDS - debut >= attente_max )); then
    echo "::error::GitHub Pages ne sert toujours pas la nouvelle version après ${attente_max}s." >&2
    exit 1
  fi
  sleep "$pause"
done

# 2. Demander à FreshRSS d'actualiser ce flux précis (fonctionne même si le flux est « désactivé »).
code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 120 --get \
  --data-urlencode 'c=feed' --data-urlencode 'a=actualize' \
  --data-urlencode "id=$FRESHRSS_FEED_ID" \
  --data-urlencode "user=$FRESHRSS_USER" \
  --data-urlencode "token=$FRESHRSS_TOKEN" \
  --data-urlencode 'ajax=1' \
  "${FRESHRSS_URL%/}/i/")" || code="000"

if [ "$code" != "200" ]; then
  echo "::error::FreshRSS a répondu HTTP $code (403 = identifiant ou jeton refusé)." >&2
  exit 1
fi
echo "FreshRSS a actualisé le flux $FRESHRSS_FEED_ID."
