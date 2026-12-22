#!/bin/bash
#SBATCH --account=rrg-kjerbi_cpu
#SBATCH --job-name=labdata_selftest
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=00:10:00
#SBATCH --output=%x_%j.out
# Packing, publishing, unpacking, and what must be refused.
# Usage, from the repository folder: sbatch tests/selftest.sbatch
source tests/common.sh
root=$SCRATCH/labdata_test/selftest_$SLURM_JOB_ID
mkdir -p "$root"
bash install.sh "$root" "$root/nearline" "$USER" || exit 1
labdata=$root/bin/labdata
version=v$(date +%F)
work=$SLURM_TMPDIR/work
data="$work/odd set"

mkdir -p "$data/sub 01/deep" "$data/sub-02" "$data/-dash" "$data/empty" "$data/\$RECYCLE.BIN"
for i in $(seq 350); do
  echo "$i" > "$data/sub 01/file $i"
  echo "$i" > "$data/sub-02/file$i"
done
echo 1 > "$data/sub 01/deep/é'q\"uote"
echo 2 > "$data/sub 01/back\\slash"
echo 3 > "$data/-dash/-n"
echo 4 > "$data/top file"
echo 5 > "$data/\$RECYCLE.BIN/x"
echo 6 > "$data/read only"
chmod 400 "$data/read only"
ln -s "../top file" "$data/sub-02/link"
ln -s /nowhere "$data/broken link"
ln "$data/sub-02/file1" "$data/sub-02/hard link"

accepts "pack one archive" "$labdata" _pack "$data" selftest "$version" no "one | archive"
accepts "publish" "$labdata" _publish "selftest__${version}__$USER"
accepts "pack several archives" \
  "$labdata" _pack "$data" selftest "$version.2" yes "several archives"
accepts "publish a second version" "$labdata" _publish "selftest__$version.2__$USER"
refuses "publish a submission twice" "no submission" \
  "$labdata" publish "selftest__$version.2__$USER"
accepts "pack a published version" "$labdata" _pack "$data" selftest "$version" no "again"
refuses "replace a published version" "already published" \
  "$labdata" _publish "selftest__${version}__$USER"
rm -rf "$root/incoming/selftest__${version}__$USER"

one=$("$labdata" tmp "selftest@$version")
same_content "unpack one archive" "$data" "$one"
several=$("$labdata" tmp selftest)
same_content "unpack several archives" "$data" "$several"
[ "$(find "$root/archives/selftest/$version.2" -name '*.tar.zst' | wc -l)" = 3 ] \
  && pass "one archive per large folder" || fail "one archive per large folder"
[ "$("$labdata" files selftest | wc -l)" = "$(find "$data" -mindepth 1 | wc -l)" ] \
  && pass "files" || fail "files"

part=$("$labdata" tmp selftest --only "sub 01/deep" --only sub-02/file5 --only "top file")
[ "$(find "$part" -type f | wc -l)" = 3 ] && cmp "$data/sub-02/file5" "$part/sub-02/file5" \
  && pass "--only with paths from several archives" || fail "--only"
accepts "edit an unpacked copy" bash -c "echo 1 >> '$part/top file'"
accepts "delete an unpacked copy" rm -r "$part"

refuses "unknown dataset" "no dataset called" "$labdata" tmp nothere
refuses "path outside the dataset" "matches --only" "$labdata" tmp selftest --only nope
refuses "folder path as a name" "not a valid dataset name" "$labdata" tmp ../../etc
refuses "unpack into /project" "unpack into scratch" \
  "$labdata" get selftest --to /project/rrg-kjerbi/x
refuses "write to a published archive" "Permission denied" \
  bash -c "echo x >> $root/archives/selftest/$version/selftest_$version.tar.zst"
echo "/nearline/rrg-kjerbi/$USER" > "$root/bin/nearline_path"
refuses "nearline copy from a job" "login node" "$labdata" tonearline selftest

submission=bad__${version}__$USER
folder=$root/incoming/$submission
"$labdata" _pack "$data" bad "$version" no "damaged on purpose"
chmod u+w "$folder"/*
printf X | dd of="$folder/bad_$version.tar.zst" bs=1 seek=200 conv=notrunc status=none
refuses "damaged archive" "does not match its checksum" "$labdata" _publish "$submission"
(cd "$folder" && sha256sum ./*.zst | sed 's:\./::' > SHA256SUMS)
refuses "damaged archive with a new checksum" "contents.tsv.gz" "$labdata" _publish "$submission"
ln -s /etc/passwd "$folder/x.tar.zst"
refuses "link in a submission" "not a regular file" "$labdata" _publish "$submission"
[ -z "$(ls -A "$root/archives/bad")" ] \
  && pass "refused submissions leave nothing" || fail "refused submissions leave files"

mkdir "$work/unreadable"
echo 1 > "$work/unreadable/file"
chmod 000 "$work/unreadable/file"
refuses "unreadable source file" "nothing was sent" \
  "$labdata" _pack "$work/unreadable" unreadable "$version" no "unreadable"
[ -d "$root/incoming/.packing_unreadable__${version}__$USER" ] \
  && fail "failed packing leaves files" || pass "failed packing leaves nothing"

"$labdata" list
"$labdata" info selftest
cat "$root/DATASETS.md"
echo SELFTEST_DONE
