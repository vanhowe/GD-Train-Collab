# Collaborator Setup And Runbook

This runbook is the portable version of the repo bootstrap. It is meant for collaborators who
do not share the original `/root/...` machine layout.

## What The Collaborator Needs

- Linux machine with visible NVIDIA GPUs
- enough disk for:
  - one local base model copy
  - restored raw train JSONL files
  - derived datasets under `data/derived`
  - checkpoints and artifacts
- Python 3 with `venv`
- network access for:
  - GitHub clone
  - Hugging Face model download

## Recommended Local Paths

Pick machine-local paths first, then export them before running any launchers.

Example:

```bash
export PROJECT_ROOT=$HOME/GD-Train-Collab
export MODEL_DIR=/data/models/Qwen2.5-7B-Instruct
export CHECKPOINT_ROOT=/data/gd_train_collab/checkpoints
export ARTIFACT_ROOT=/data/gd_train_collab/artifacts
```

Avoid hard-coding `/root/autodl-tmp` unless that path really exists on the collaborator machine.

## Step 1: Clone The Repo

```bash
git clone https://github.com/vanhowe/GD-Train-Collab.git
cd GD-Train-Collab
```

## Step 2: Install The Python Environment

```bash
bash scripts/install_env.sh
source .venv/bin/activate
```

The install script uses `requirements.txt` in this repo.

## Step 3: Download The Base Model From Hugging Face

The repo expects a local model directory, not a Git-tracked model artifact.

Example:

```bash
export MODEL_DIR=/data/models/Qwen2.5-7B-Instruct
huggingface-cli download Qwen/Qwen2.5-7B-Instruct --local-dir "$MODEL_DIR"
```

Then point the repo at that local path:

```bash
export MODEL_NAME="$MODEL_DIR"
export TOKENIZER_MODEL_NAME="$MODEL_DIR"
```

If the collaborator prefers another local mirror path, that is fine as long as both env vars point
to a valid local model/tokenizer directory.

## Step 4: Choose Checkpoint / Artifact Locations

```bash
export CHECKPOINT_ROOT=/data/gd_train_collab/checkpoints
export ARTIFACT_ROOT=/data/gd_train_collab/artifacts
mkdir -p "$CHECKPOINT_ROOT" "$ARTIFACT_ROOT"
```

These locations should be on the larger disk, not inside the git worktree unless that is intended.

## Step 5: Restore Raw Data And Materialize Derived Datasets

The repo carries GitHub-safe chunk files for the large raw train JSONL inputs. Rebuild the local
package layout first:

```bash
bash scripts/prepare_data_layout.sh
```

This does two things:

- restores raw train files from `data/github_chunks/**`
- validates expected local package paths via `scripts/validate_assets.py`

Then build the derived datasets:

```bash
bash scripts/materialize_all_derived_datasets.sh
```

If the collaborator only wants to validate the cheap bootstrap first:

```bash
bash scripts/materialize_math_10k.sh
MODEL_NAME="$MODEL_DIR" TOKENIZER_MODEL_NAME="$MODEL_DIR" \
bash scripts/materialize_code_10k.sh
```

## Step 6: Pick The Hardware Env

Default main runs target `16 x A800` through:

```bash
configs/hardware/a800x16.env
```

If the collaborator machine is not `16 x A800`, switch to a matching env file, for example:

```bash
export HARDWARE_ENV=$PWD/configs/hardware/a800x2.env
```

If needed, create a new env file by copying one of the existing hardware configs and changing:

- `NUM_GPUS`
- `MASTER_PORT`
- `CUDA_VISIBLE_DEVICES`
- `PER_DEVICE_BATCH`
- `GRAD_ACC`
- `FSDP_MODE`

## Step 7: Run Experiments In The Intended Order

Paper-facing order:

1. Stage 1 main experiments on `math` and `code`
2. Stage 2 main experiments on `medical`
3. 10k lambda sweep on `math` / `code`
4. 10k partial-rate sweep on `math` / `code`

### Stage 1

```bash
MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="math code" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh
```

### Stage 2

```bash
MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="medical" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh
```

### Stage 3

```bash
CHECKPOINT_ROOT=/data/gd_train_collab/lambda10k/checkpoints \
ARTIFACT_ROOT=/data/gd_train_collab/lambda10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATIO="0.50" \
SWEEP_METHODS="gdsdft_l04 gdsdft_l06 gdsdft_l08 gdsdft_l10 gdsdft_l12 gdsdft_l14" \
bash scripts/launch_10k_lambda_sweep.sh
```

### Stage 4

```bash
CHECKPOINT_ROOT=/data/gd_train_collab/partial10k/checkpoints \
ARTIFACT_ROOT=/data/gd_train_collab/partial10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATES="0.25 0.50 0.75" \
BASELINE_PARTIAL_RATIO="0.50" \
SWEEP_METHOD="gdsdft_l08" \
bash scripts/launch_10k_partial_rate_sweep.sh
```

## What Gets Saved Where

- training checkpoints: `$CHECKPOINT_ROOT/<run_name>`
- training logs: `$ARTIFACT_ROOT/<run_name>.log`
- GPU usage logs for distill runs: `$ARTIFACT_ROOT/<run_name>_gpu.csv`
- distill step metrics: `<checkpoint_run_dir>/metrics_history.jsonl`
- eval outputs: `$ARTIFACT_ROOT/<run_name>/evals/...`

## Metric / Eval Notes

- distill methods (`sdft`, `gdsdft_*`) write process metrics such as:
  - `entropy`
  - `teacher_entropy`
  - `overlap_ratio`
  - `privileged_belief_shift`
  - `residual_capture_ratio`
  - `anchor_drift_to_partial`
- automatic eval runs after each launcher via `scripts/launch_domain_suite.sh`
- result aggregation is handled by:
  - `scripts/collect_results.py`
  - `scripts/make_paper_tables.py`

## FSDP Safety Defaults

The current validated default is:

- `FSDP_STATE_DICT_TYPE=FULL_STATE_DICT`
- model-only checkpoints by default

Additional guards now fail earlier and more clearly when:

- the expected GPU count is not visible
- disk is too tight for optimizer-state checkpointing

If a collaborator explicitly wants optimizer-state checkpoints again, they can set:

```bash
export LATEST_CHECKPOINT_KEEP_OPTIMIZER=1
```

but the model-only default is the safer collaborator path.

