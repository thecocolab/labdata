# labdata

`labdata` gives the members of the CoCo Lab access to the lab's shared datasets on the Alliance cluster fir. Each dataset is stored as one compressed archive, or as several archives when it is large. You unpack a copy when you need it, on one of two disks:

- **scratch**: your personal working space on fir (`$SCRATCH`), where old files are deleted by the system;
- **the node's temporary disk**: a disk on the machine that runs your job (`$SLURM_TMPDIR`), erased when the job ends.

The lab's shared space, `/project/rrg-kjerbi`, can hold 500,000 files. One unpacked dataset can take 48,000 of them, and its archives take fewer than 40.

## Setup

Run this once on fir:

```bash
echo 'export PATH=/project/rrg-kjerbi/shared/bin:$PATH' >> ~/.bashrc
source ~/.bashrc
labdata list
```

`/project/rrg-kjerbi/shared/DATASETS.md` lists the datasets, their latest versions and what changed in each version.

## Use a dataset

| Command | What it does |
|---|---|
| `labdata list` | Lists the datasets with their latest version, size and location |
| `labdata info NAME` | Shows the versions of a dataset and what changed in each |
| `labdata files NAME [TEXT]` | Lists the paths inside a dataset without unpacking it. With `TEXT`, lists only the paths that contain it |
| `labdata get NAME [NAME2 ...]` | Submits a job that unpacks the datasets into `$SCRATCH/labdata/NAME_VERSION` |
| `labdata tmp NAME [NAME2 ...]` | Inside a job, unpacks the datasets on the node's temporary disk and prints the path of each folder |

`get` and `tmp` accept these options:

- `--only PATH` unpacks one file or folder of the dataset. Repeat the option for several paths.
- `--to FOLDER` unpacks into another folder. `get` refuses folders in `/project` and `/home`.

`NAME` alone means the latest version. `NAME@v2026-12-21` means the version of that date.

In a job script:

```bash
data=$(labdata tmp NAME) || exit 1
python my_analysis.py --data "$data" --out "$SCRATCH/my_results"
```

[`example_job.sh`](example_job.sh) is a complete job script. You can edit and delete the copies you unpack.

## Add a dataset or a new version

```bash
labdata add FOLDER --name NAME --note "what changed in this version"
```

This submits a job that packs the folder and compares every byte of the archive with it. The folder is not changed. The result is a submission, which appears in `DATASETS.md` after it is published. For a folder above about 200 GB, add `--split`, which makes one archive per large subfolder. `--hours N` changes the time limit of the job, which is 12 hours by default.

Check that the terms of use of the dataset allow every member of the group to read it before you add it.

A published version is never modified. To correct a dataset, add a new version with a note that describes the correction.

## Manage the archives

These commands need write access to the archives:

| Command | What it does |
|---|---|
| `labdata incoming` | Lists the submissions |
| `labdata publish SUBMISSION` | Checks a submission and adds it as a new version |
| `labdata tonearline NAME` | Copies a dataset to nearline and checks the copy. The project copy is kept |
| `labdata free NAME@VERSION` | Deletes the project copy, after checking that the nearline copy is on tape |
| `labdata fromnearline NAME` | Copies a dataset from nearline back to project |
| `labdata catalog` | Rewrites `DATASETS.md` |

Nearline is the cluster's tape storage. Jobs on fir cannot read it. For a dataset stored only on nearline, `get` copies the archives to your scratch before it submits the job, so run it on a login node. Reading a file back from tape can take hours. `tmp` cannot unpack such a dataset.

## Install or update

On fir, from this folder:

```bash
bash install.sh /project/rrg-kjerbi/shared /nearline/rrg-kjerbi/shared/archives USER...
```

`USER...` are the usernames that can write to the archives. Other group members can read them. Wait until no `labdata` job is running before an update. The published datasets are not modified.

## Tests

```bash
sbatch tests/selftest.sbatch
bash tests/nearline.sh
sbatch tests/verify_dataset.sbatch NAME ORIGINAL PATH [full]
```

`selftest.sbatch` packs, publishes and unpacks a small dataset, and checks that damaged submissions are refused. `nearline.sh` tests the nearline commands and runs on a login node. `verify_dataset.sbatch` compares a published dataset with its original folder.
