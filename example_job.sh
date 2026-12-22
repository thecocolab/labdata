#!/bin/bash
#SBATCH --account=rrg-kjerbi_cpu
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=03:00:00
# Copy this file, edit it, then run: sbatch my_job.sh
export PATH=/project/rrg-kjerbi/shared/bin:$PATH

# unpack the dataset on the node's temporary disk, which is erased when the job ends
data=$(labdata tmp labdata_example) || exit 1
ls "$data"

# write results to scratch
# python my_analysis.py --data "$data" --out "$SCRATCH/my_results"
