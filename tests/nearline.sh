#!/bin/bash
# Nearline commands on a dataset of a few kilobytes.
# Usage, on a login node (jobs cannot see nearline): bash tests/nearline.sh
# The last step submits a job; its result is in the log named at the end.
cd "$(dirname "$0")/.." || exit 1
source tests/common.sh
base=$SCRATCH/labdata_test/nearline_$$
root=$base/shared
nearline=/nearline/rrg-kjerbi/$USER/labdata_test_$$
export SCRATCH=$base/scratch
mkdir -p "$root" "$SCRATCH" "$base/tiny/a" "$base/tiny/b" "$base/fake"
bash install.sh "$root" "$nearline" "$USER" || exit 1
labdata=$root/bin/labdata
version=v$(date +%F)
archive=tiny/$version/tiny_$version.tar.zst

wait_for() { # TEXT LOG_NAME
  local i
  for i in $(seq 40); do
    if grep -q "$1" "$SCRATCH/labdata/logs/$2"* 2> /dev/null; then
      return 0
    fi
    sleep 1
  done
  cat "$SCRATCH/labdata/logs/$2"*
  return 1
}

seq 2000 > "$base/tiny/a/one"
echo 2 > "$base/tiny/b/two words"
# answers as if every file were on tape: a new copy reaches the tape only hours later
printf '#!/bin/bash\necho "$2: (0x00000009) exists archived, archive_id:1"\n' > "$base/fake/lfs"
chmod +x "$base/fake/lfs"

export SLURM_CPUS_PER_TASK=1
accepts "pack" "$labdata" _pack "$base/tiny" tiny "$version" no "nearline test"
accepts "publish" "$labdata" _publish "tiny__${version}__$USER"
unset SLURM_CPUS_PER_TASK

refuses "free without a nearline copy" "run this before" "$labdata" free "tiny@$version"
"$labdata" tonearline tiny
wait_for "matches its checksums" labdata_tonearline
accepts "copy to nearline" cmp "$root/archives/$archive" "$nearline/$archive"
refuses "free while the copy is not on tape" "not on tape" "$labdata" free "tiny@$version"
refuses "free without confirmation" "not confirmed" \
  env PATH="$base/fake:$PATH" "$labdata" free "tiny@$version"
echo tiny | PATH=$base/fake:$PATH "$labdata" free "tiny@$version"
[ ! -e "$root/archives/$archive" ] && [ -f "$root/archives/tiny/$version/contents.tsv.gz" ] \
  && pass "free" || fail "free"
[[ $("$labdata" list) == *" nearline"* ]] && pass "list shows nearline" || fail "list"

"$labdata" fromnearline tiny
wait_for "back on project" labdata_fromnearline
accepts "copy back to project" cmp "$root/archives/$archive" "$nearline/$archive"
echo tiny | PATH=$base/fake:$PATH "$labdata" free "tiny@$version"

"$labdata" get tiny
wait_for "Submitted job" labdata_fetch && pass "copy to scratch and submit the job" || fail "get"
echo "When the job ends, this must print nothing:"
echo "diff -r $base/tiny $SCRATCH/labdata/tiny_$version"
