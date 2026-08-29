#!/bin/bash
# Puxa o repo no VPS pouco antes do server save (06:05 UTC), para que o
# restart automatico do save aplique as mudancas sem kick fora de hora.
#
# Instalado pelo /etc/cron.d/tibiaserver-autopull as 05:50 UTC. Cobre so o
# que e bind mount (Lua, XML, config-overrides.lua): C++ do server, imagens
# de MyAAC/login-server/gauth e o client continuam no botao "Deploy server"
# / publish_client.ps1.
set -euo pipefail

REPO=/opt/tibiaserver
LOG=/var/log/tibiaserver-autopull.log

exec >>"$LOG" 2>&1
echo "--- $(date -u '+%Y-%m-%d %H:%M:%S UTC') ---"

cd "$REPO"

# Nao puxa por cima de alteracao local em arquivo versionado: o --ff-only
# abortaria no meio e o repo ficaria num estado que ninguem pediu.
if ! git diff --quiet || ! git diff --cached --quiet; then
	echo "ABORTADO: ha alteracao local em arquivo versionado"
	git status --porcelain --untracked-files=no
	exit 1
fi

before=$(git rev-parse HEAD)
git fetch --quiet origin main
after=$(git rev-parse origin/main)

if [ "$before" = "$after" ]; then
	echo "sem novidade ($(git rev-parse --short HEAD))"
	exit 0
fi

git pull --ff-only --quiet origin main
echo "$(git rev-parse --short "$before") -> $(git rev-parse --short HEAD)"
git log --oneline "$before..HEAD"

# Mantem o log curto sem depender de logrotate.
if [ "$(wc -l <"$LOG")" -gt 2000 ]; then
	tail -n 1000 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
