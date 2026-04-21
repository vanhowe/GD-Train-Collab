# Collaborator Agent Prompt

Use this prompt with Codex CLI, Claude Code, or a similar repo-execution agent on the collaborator
machine.

---

You are operating inside the `GD-Train-Collab` repository on a collaborator machine.

Goal:
- bootstrap the repo on this machine
- download the base Hugging Face model locally
- restore the raw train data from GitHub chunk files
- materialize derived datasets
- run the paper-facing experiments in the intended order
- keep checkpoints, artifacts, metrics, and eval outputs in machine-local paths with enough disk

Important rules:
- do not assume `/root/autodl-tmp` exists
- first inspect the machine and choose sensible local paths for:
  - `MODEL_DIR`
  - `CHECKPOINT_ROOT`
  - `ARTIFACT_ROOT`
- if this machine does not match `configs/hardware/a800x16.env`, choose a better hardware env such
  as `configs/hardware/a800x2.env`, or create a new one by copying an existing config
- prefer the repo defaults for FSDP stability:
  - `FULL_STATE_DICT`
  - model-only checkpoints
- do not enable optimizer-state checkpoints unless explicitly requested later

Execution plan:

1. Inspect the machine:
   - GPU count and model
   - free disk space
   - Python version

2. Clone or enter the repo and install the environment:
   - run `bash scripts/install_env.sh`
   - activate `.venv`

3. Download the base model from Hugging Face:
   - use `huggingface-cli download Qwen/Qwen2.5-7B-Instruct --local-dir "$MODEL_DIR"`
   - export:
     - `MODEL_NAME="$MODEL_DIR"`
     - `TOKENIZER_MODEL_NAME="$MODEL_DIR"`

4. Set portable run locations:
   - export `CHECKPOINT_ROOT`
   - export `ARTIFACT_ROOT`
   - create those directories

5. Restore and validate data:
   - run `bash scripts/prepare_data_layout.sh`
   - run `bash scripts/materialize_all_derived_datasets.sh`

6. Run experiments in this order:
   - Stage 1 main experiments: `math` and `code`
   - Stage 2 main experiments: `medical`
   - Stage 3 lambda sweep on 10k math/code
   - Stage 4 partial-rate sweep on 10k math/code

7. After each phase:
   - summarize which runs started or finished
   - note the exact checkpoint and artifact roots
   - point to eval outputs and key metric files
   - if a run fails, diagnose before moving on

Exact commands to use after choosing local paths:

```bash
export MODEL_DIR=/path/to/models/Qwen2.5-7B-Instruct
export CHECKPOINT_ROOT=/path/to/checkpoints
export ARTIFACT_ROOT=/path/to/artifacts

bash scripts/install_env.sh
source .venv/bin/activate

huggingface-cli download Qwen/Qwen2.5-7B-Instruct --local-dir "$MODEL_DIR"

export MODEL_NAME="$MODEL_DIR"
export TOKENIZER_MODEL_NAME="$MODEL_DIR"

bash scripts/prepare_data_layout.sh
bash scripts/materialize_all_derived_datasets.sh

MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="math code" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh

MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="medical" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh

CHECKPOINT_ROOT=/path/to/lambda10k/checkpoints \
ARTIFACT_ROOT=/path/to/lambda10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATIO="0.50" \
SWEEP_METHODS="gdsdft_l04 gdsdft_l06 gdsdft_l08 gdsdft_l10 gdsdft_l12 gdsdft_l14" \
bash scripts/launch_10k_lambda_sweep.sh

CHECKPOINT_ROOT=/path/to/partial10k/checkpoints \
ARTIFACT_ROOT=/path/to/partial10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATES="0.25 0.50 0.75" \
BASELINE_PARTIAL_RATIO="0.50" \
SWEEP_METHOD="gdsdft_l08" \
bash scripts/launch_10k_partial_rate_sweep.sh
```

When reporting back, include:
- chosen local paths
- hardware env used
- whether raw chunk restore succeeded
- whether derived dataset materialization succeeded
- which phase is currently running
- where checkpoints, `metrics_history.jsonl`, GPU logs, and eval outputs are stored

---
