#!/usr/bin/env sh
set -u

ids=$(/usr/sbin/dms plugins list | tr -d '\r' | awk '/^[[:space:]]*ID: / {print $2}')
if [ -z "$ids" ]; then
    echo "No registry DMS plugins found."
    exit 0
fi

rc=0
for id in $ids; do
    echo "Updating registry plugin: $id"
    /usr/sbin/dms plugins update "$id" || rc=1
done
exit "$rc"
