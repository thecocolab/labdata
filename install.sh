#!/bin/bash
# Usage: install.sh ROOT NEARLINE_FOLDER USER...
# Creates ROOT/{bin,archives,incoming} and NEARLINE_FOLDER, and sets their permissions.
# USER... are the usernames that can write to the archives. Other group members can read them.
set -euo pipefail

[ $# -ge 3 ] || { echo "usage: install.sh ROOT NEARLINE_FOLDER USER..." >&2; exit 1; }
root=$1
nearline=$2
shift 2
source=$(dirname "$(readlink -f "$0")")
group=rrg-kjerbi

rights=u::rwx,g::r-x,m::rwx,o::---
for user in "$@"; do
  rights=$rights,u:$user:rwx
done

mkdir -p "$root"/{bin,archives,incoming} "$nearline"
chgrp "$group" "$root"/{bin,archives,incoming} "$nearline"

# bin: group members run the commands and cannot edit them
setfacl -b "$root/bin"
chmod 2750 "$root/bin"
install -m 750 -g "$group" "$source/labdata" "$root/bin/labdata"
install -m 640 -g "$group" "$source/example_job.sh" "$root/bin/example_job.sh"
echo "$nearline" > "$root/bin/nearline_path"
chmod 640 "$root/bin/nearline_path"

for folder in "$root/archives" "$nearline"; do
  chmod 2770 "$folder"
  setfacl -b "$folder"
  setfacl -m "$rights" "$folder"
  setfacl -d -m "$rights" "$folder"
done

# incoming: group members add submissions; the sticky bit stops them deleting those of others
setfacl -b "$root/incoming"
setfacl -d -m "$rights" "$root/incoming"
chmod 3770 "$root/incoming"

ln -sfn archives/DATASETS.md "$root/DATASETS.md"
"$root/bin/labdata" catalog
echo "installed in $root"
