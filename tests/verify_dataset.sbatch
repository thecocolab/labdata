#!/bin/bash
#SBATCH --account=rrg-kjerbi_cpu
#SBATCH --job-name=labdata_verify
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=01:00:00
#SBATCH --output=%x_%j.log
# Compares a published dataset with its original folder, which is only read.
# Usage, from the repository folder: sbatch tests/verify_dataset.sbatch NAME ORIGINAL PATH [full]
# PATH is unpacked with --only. "full" also unpacks and compares the whole dataset.
source tests/common.sh
labdata=/project/rrg-kjerbi/shared/bin/labdata
name=$1
original=$2
path=$3

accepts "list of paths" cmp <("$labdata" files "$name" | LC_ALL=C sort) \
  <(find "$original" -mindepth 1 -printf '%P\n' | LC_ALL=C sort)
part=$("$labdata" tmp "$name" --only "$path")
same_content "--only $path" "$original/$path" "$part/$path"
if [ "${4:-}" = full ]; then
  whole=$("$labdata" tmp "$name")
  same_content "whole dataset" "$original" "$whole"
fi
echo VERIFY_DONE
