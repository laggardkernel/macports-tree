#!/bin/sh
server="@@PREFIX@@/share/@@NAME@@/server/index.ts"
bun="@@PREFIX@@/bin/bun"
if [ "$1" = "--env-file" ]; then
    exec "$bun" --env-file="$2" "$server"
fi
exec "$bun" "$server"
