#!/usr/bin/env bash
# Zet de site (alle bestanden in git, behalve tools/) online op Combell.
# Gebruik: bash tools/deploy.sh   (vanuit de map van de site)
# Vereist de SSH-sleutel ~/.ssh/nbdigital_combell (toegevoegd in my.combell.com > SSH).
set -euo pipefail
cd "$(dirname "$0")/.."
KEY="$HOME/.ssh/nbdigital_combell"
HOST="nb-digitalbe@nbdigi.ssh.webhosting.be"
WWW="/data/sites/web/nb-digitalbe/www"
SSH=(ssh -i "$KEY" -o IdentitiesOnly=yes -o ConnectTimeout=20 -o BatchMode=yes -o LogLevel=ERROR "$HOST")

git ls-files -z | grep -zv '^tools/' | xargs -0 tar -czf - \
  | "${SSH[@]}" "cd $WWW && tar -xzf - && echo 'Geupload:' && find . -type f | wc -l"

curl -s -o /dev/null -w "https://nb-digital.be/ -> %{http_code}\n" https://nb-digital.be/
