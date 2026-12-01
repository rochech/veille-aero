#!/usr/bin/env bash
# Tests de .github/scripts/actualiser-freshrss.sh avec un faux serveur local.
set -u
ici="$(cd "$(dirname "$0")" && pwd)"
script="$ici/../.github/scripts/actualiser-freshrss.sh"
tmp="$(mktemp -d)"; trap '[ "$pid" -gt 0 ] && kill $pid 2>/dev/null; rm -rf "$tmp"' EXIT
echo ancien > "$tmp/ancien.xml"; echo nouveau > "$tmp/nouveau.xml"
echc=0; pid=0

lancer() { # $1 = bascule
  if [ "$pid" -gt 0 ]; then kill $pid 2>/dev/null; wait $pid 2>/dev/null; fi
  : > "$tmp/journal"
  port=$((20000 + RANDOM % 20000))
  python3 -I "$ici/faux_serveur.py" $port "$tmp/ancien.xml" "$tmp/nouveau.xml" "$1" "$tmp/journal" & pid=$!
  for _ in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$port/" && break; sleep 0.1; done
  export FRESHRSS_URL="http://127.0.0.1:$port/fr" FRESHRSS_USER=moi FRESHRSS_TOKEN='s&cret' FRESHRSS_FEED_ID=42
  export FLUX_PUBLIC="http://127.0.0.1:$port/veille.xml" FLUX_LOCAL="$tmp/nouveau.xml" PAUSE=0.2 ATTENTE_MAX=3
}
verifier() { # $1 nom, $2 code attendu, $3 nb d'appels FreshRSS attendus, $4 code obtenu
  local n; n=$(wc -l < "$tmp/journal")
  if [ "$4" = "$2" ] && [ "$n" = "$3" ]; then echo "OK   $1"; else echo "ÉCHEC $1 (code $4, appels $n)"; echc=1; fi
}

lancer 0;  "$script" >/dev/null 2>&1; verifier "nouvelle version déjà en ligne -> actualise" 0 1 $?
lancer 3;  "$script" >/dev/null 2>&1; verifier "attend la mise en ligne puis actualise" 0 1 $?
lancer 999; "$script" >/dev/null 2>&1; verifier "jamais en ligne -> échec sans appeler FreshRSS" 1 0 $?
lancer 0; FRESHRSS_TOKEN=faux "$script" >/dev/null 2>&1; verifier "jeton refusé (403) -> échec" 1 1 $?
lancer 0; FRESHRSS_FEED_ID=abc "$script" >/dev/null 2>&1; verifier "numéro de flux invalide -> échec" 2 0 $?
lancer 0; FRESHRSS_TOKEN= "$script" >/dev/null 2>&1; verifier "jeton manquant -> échec" 2 0 $?
lancer 0; FRESHRSS_URL=http://127.0.0.1:1/fr "$script" >/dev/null 2>&1; verifier "FreshRSS injoignable -> échec" 1 0 $?
exit $echc
