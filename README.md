# veille-aero

Flux RSS de veille aéronautique quotidienne (Transavia, Air France, Boeing 737 NG, Airbus, secteur).

Flux : https://rochech.github.io/veille-aero/veille.xml

Le fichier `veille.xml` est mis à jour chaque matin par une tâche planifiée.

## Actualisation dans FreshRSS

Dans FreshRSS, ce flux est « désactivé » (case à côté de « Ne pas automatiquement rafraîchir plus souvent que », section Informations) : il n'est jamais actualisé
automatiquement. À chaque publication GitHub Pages, la GitHub Action
`Actualiser FreshRSS` attend que la nouvelle version de `veille.xml` soit en
ligne, puis demande à FreshRSS d'actualiser ce seul flux.

Secrets à créer (Settings › Secrets and variables › Actions) :

| Secret | Valeur |
| --- | --- |
| `FRESHRSS_URL` | adresse de FreshRSS jusqu'à `/p` (ex. `https://exemple.net/freshrss/p`) |
| `FRESHRSS_USER` | identifiant FreshRSS |
| `FRESHRSS_TOKEN` | jeton FreshRSS (Configuration › Profil) |
| `FRESHRSS_FEED_ID` | numéro du flux (le `id=` de sa page de réglages) |

Test manuel : onglet Actions › Actualiser FreshRSS › Run workflow.
En cas d'échec, GitHub envoie un e-mail. Tests du script : `tests/test-actualiser.sh`.
