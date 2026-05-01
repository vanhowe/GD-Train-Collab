# GD-Train-Collab

This repo is a collaborator-facing package for large-scale multi-GPU experiments on:

Important status:
- this GitHub repo is the lightweight collaborator code/config package
- OPD-style process metrics are already wired into `sdft` and `gdsdft` logging
- large training data is not bundled in Git; see `data/README.md`
- the three raw training datasets can now be shipped as GitHub-safe chunk files and restored locally via `bash scripts/prepare_data_layout.sh`
- the currently validated FSDP checkpoint path is `FULL_STATE_DICT` + model-only checkpoints
- sharded FSDP optimizer-state saving is still under debugging, so the launchers default to model-only checkpoints for stability
- math (`NuminaMath 100k`)
- code (`Code 100k` source package; current filtered materialization yields `95,719` usable rows)
- medical (`Medical QA 50k clean`)

Supported training methods:
- `sft`
- `asft`
- `sdft`
- `gdsdft` main-comparison variants:
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l12`
- `gdsdft` detailed 10k lambda-sweep variants:
  - `gdsdft_l04`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l10`
  - `gdsdft_l12`
  - `gdsdft_l14`

Default hardware target:
- single node
- `16 x A800`
- `bf16`
- checkpoint every `50` optimizer steps

## Quick Start

```bash
bash scripts/install_env.sh
bash scripts/prepare_data_layout.sh
bash scripts/materialize_all_derived_datasets.sh
bash scripts/launch_main_experiments.sh
```

`prepare_data_layout.sh` now restores any tracked raw-train chunk bundles from `data/github_chunks/`
before validating the package layout.

Or run all domains:

```bash
bash scripts/launch_full_suite.sh
```

For the detailed 10k lambda sweep on math/code at fixed `partial_ratio=0.5`:

```bash
bash scripts/launch_10k_lambda_sweep.sh
```

For the 10k partial-rate ablation on math/code with `lambda=0.8`, `max_prompt_length=1024`,
`max_completion_length=1024`, and baseline comparisons (`sft`, `asft`, `sdft`):

```bash
bash scripts/launch_10k_partial_rate_sweep.sh
```

Useful overrides:
- `PARTIAL_RATES="0.25 0.50 0.75"` to control the sweep grid
- `DOMAINS="math code"` to choose domains
- `MATERIALIZE_ONLY=1` to prepare datasets without launching training
- `SKIP_BASELINES=1` or `SKIP_SWEEP=1` to run only one side of the ablation
- `LATEST_CHECKPOINT_KEEP_OPTIMIZER=1` to opt back into optimizer-state checkpoints while FSDP debugging continues

## Math Eval Benchmarks

The repo now carries ASFT-aligned math benchmark JSONL files under:

- `data/asft_math_data/eval_data/math500_eval.jsonl`
- `data/asft_math_data/eval_data/minerva_math_eval.jsonl`
- `data/asft_math_data/eval_data/olympiadbench_oe_to_maths_en_comp_eval.jsonl`
- `data/asft_math_data/eval_data/aime_2024_eval.jsonl`
- `data/asft_math_data/eval_data/amc_2023_eval.jsonl`

`math500_eval.jsonl` is intentionally copied from the ASFT math eval source without modification.

To evaluate a final export or the latest checkpoint from a run directory:

```bash
RUN_DIR=/path/to/checkpoint_run \
RUN_NAME=my_run \
bash scripts/run_math_eval_benchmarks.sh
```

The wrapper prefers `RUN_DIR/final` when it exists and otherwise falls back to the latest `checkpoint-*`.

## Code Eval Benchmarks

The repo now also carries code evaluation benchmarks directly under:

- `data/packages/code/eval/humanevalplus_eval.jsonl`
- `data/packages/code/eval/mbppplus_eval.jsonl`

These files mirror the EvalPlus evaluation sets used by `eval_code.py`, so collaborators can run code evals
without depending on a live EvalPlus dataset download at runtime.

`eval_code.py` now checks these repo-local JSONL files first and only falls back to `evalplus.data`
when the local files are missing.

## Portable Collaborator Handoff

If the collaborator is not using this exact `/root` layout, start from these three handoff files:

- `docs/COLLAB_SETUP_AND_RUNBOOK.md` for the portable step-by-step bootstrap and experiment order
- `docs/COLLAB_AGENT_PROMPT.md` for Codex CLI / Claude Code style execution agents
- `docs/COLLAB_CHECKLIST.md` for short progress reports and acceptance checkpoints

The short version is:

```bash
git clone https://github.com/vanhowe/GD-Train-Collab.git
cd GD-Train-Collab

# 1) Create the Python env from this repo.
bash scripts/install_env.sh

# 2) Download the base model from Hugging Face into any local path with enough disk.
export MODEL_DIR=/path/to/models/Qwen2.5-7B-Instruct
huggingface-cli download Qwen/Qwen2.5-7B-Instruct --local-dir "$MODEL_DIR"

# 3) Point the repo to local model / checkpoint / artifact locations.
export MODEL_NAME="$MODEL_DIR"
export TOKENIZER_MODEL_NAME="$MODEL_DIR"
export CHECKPOINT_ROOT=/path/to/checkpoints
export ARTIFACT_ROOT=/path/to/artifacts

# 4) Restore raw train data from GitHub chunk files, then materialize derived datasets.
bash scripts/prepare_data_layout.sh
bash scripts/materialize_all_derived_datasets.sh

# 5) Launch experiments in the documented stage order.
bash scripts/launch_main_experiments.sh
```

Important portability note:
- do not assume `/root/autodl-tmp`; collaborators should set `MODEL_NAME`, `TOKENIZER_MODEL_NAME`,
  `CHECKPOINT_ROOT`, and `ARTIFACT_ROOT` to machine-local paths with enough space
- if the machine is not `16 x A800`, switch `HARDWARE_ENV` to a matching file such as
  `configs/hardware/a800x2.env`, or create a similar env file for the target node

## Verified Collaborator Bootstrap

This path was re-validated on a fresh GitHub clone on `2026-04-21`:

```bash
source /etc/network_turbo
git clone https://github.com/vanhowe/GD-Train-Collab.git
cd GD-Train-Collab

bash scripts/prepare_data_layout.sh
bash scripts/materialize_math_10k.sh
MODEL_NAME=/root/autodl-tmp/qwen2.5-7b-instruct \
TOKENIZER_MODEL_NAME=/root/autodl-tmp/qwen2.5-7b-instruct \
bash scripts/materialize_code_10k.sh
```

What this fresh-clone validation confirmed:
- `prepare_data_layout.sh` restores the raw-train JSONL files from the checked-in chunk bundles
- `validate_assets.py` passes after the chunk restore
- `materialize_math_10k.sh` successfully rebuilt the 10k dual math dataset
- `materialize_code_10k.sh` successfully rebuilt the 10k dual code dataset using the local Qwen2.5 tokenizer
- local `package_local_assets.py` remains available when you want to refresh the repo from the canonical raw-data locations

## Recommended Experiment Order

1. Start Stage 1 main experiments first:
   - domains: `math`, `code`
   - methods: `sft`, `asft`, `sdft`, `gdsdft_l06`, `gdsdft_l08`, `gdsdft_l12`
2. Then run Stage 2 main experiments:
   - domains: `medical`
   - methods: `sft`, `asft`, `sdft`, `gdsdft_l06`, `gdsdft_l08`, `gdsdft_l12`
3. After the main runs are in flight, run the denser lambda study on cheaper data:
   - domains: `math10k`, `code10k`
   - fixed `partial_ratio=0.5`
   - lambdas: `0.4 / 0.6 / 0.8 / 1.0 / 1.2 / 1.4`
4. Then run the 10k partial-rate study:
   - domains: `math10k`, `code10k`
   - `partial_ratio in {0.25, 0.50, 0.75}`
   - anchor method: `gdsdft_l08`

This keeps the paper-facing main table small while moving the more detailed lambda analysis onto the cheaper 10k setting.

## Main Experiment Checklist

Use this order when you want the collaborator or another LLM to execute the runs directly.

```bash
cd /root/DualSDFT-collab

# Put large checkpoints/artifacts on the larger disk.
export CHECKPOINT_ROOT=/root/autodl-tmp/dualsdft_main/checkpoints
export ARTIFACT_ROOT=/root/autodl-tmp/dualsdft_main/artifacts

# Stage 1: start the paper-facing main experiments first.
MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="math code" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh

# Stage 2: start medical after math/code are already running or complete.
MAIN_METHODS="sft asft sdft gdsdft_l06 gdsdft_l08 gdsdft_l12" \
STAGE1_DOMAINS="medical" \
STAGE2_DOMAINS="" \
bash scripts/launch_main_experiments.sh

# Stage 3: detailed lambda sweep on cheaper 10k data at fixed partial=0.5.
CHECKPOINT_ROOT=/root/autodl-tmp/dualsdft_lambda10k/checkpoints \
ARTIFACT_ROOT=/root/autodl-tmp/dualsdft_lambda10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATIO="0.50" \
SWEEP_METHODS="gdsdft_l04 gdsdft_l06 gdsdft_l08 gdsdft_l10 gdsdft_l12 gdsdft_l14" \
bash scripts/launch_10k_lambda_sweep.sh

# Stage 4: partial-rate sweep with lambda=0.8 as the anchor.
CHECKPOINT_ROOT=/root/autodl-tmp/dualsdft_partial10k/checkpoints \
ARTIFACT_ROOT=/root/autodl-tmp/dualsdft_partial10k/artifacts \
DOMAINS="math code" \
PARTIAL_RATES="0.25 0.50 0.75" \
BASELINE_PARTIAL_RATIO="0.50" \
SWEEP_METHOD="gdsdft_l08" \
bash scripts/launch_10k_partial_rate_sweep.sh
```

## Collaborator / LLM Note

If a collaborator or another LLM is executing this repo, ask them to:
- run the blocks in `Main Experiment Checklist` in order
- start with the full-data main experiments before any 10k ablations
- keep large checkpoints and artifacts under `/root/autodl-tmp`
- copy compact summaries such as `collect_results.csv`, report bundles, and key metric notes back into `/root` or the repo after each phase
- if FSDP save stability is the priority, stay with the default launcher behavior (`FULL_STATE_DICT` + model-only checkpoints)

## Important Defaults

- base model: `/root/autodl-tmp/qwen2.5-7b-instruct`
- max prompt length: `2048`
- max completion length: `4096`
- partial rate: `0.5`
- save every `50` steps
- methods per domain:
  - `sft`
  - `asft`
  - `sdft`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l12`

## Materialized Data Snapshot

- math dual training set: `100,000` rows at `data/derived/math_dual_100k/datasets/train_dual_numinamath_cot_100k_sdft_prefixhalf`
- code dual training set: `95,719` rows at `data/derived/code_100k/datasets/train_dual_code_magicoder_prefixhalf`
- medical clean dual training set: `50,000` rows at `data/derived/medical_clean_50k/datasets/train_dual_medmcqa_clean_50000_prefixhalf`
- medical cleaning retained `74,261 / 100,000` candidates before deterministic downsampling to `50,000`

If `Qwen/Qwen3-4B` is not already downloaded locally during code materialization, set `TOKENIZER_MODEL_NAME` to any compatible local tokenizer path.

## Repo Status

This initial scaffold includes:
- standalone copies of the current training/eval code
- 16-GPU launchers for SFT/ASFT/SDFT/GD-SDFT
- dataset packaging and extraction helpers
- result collection/table generation scaffolding
- GitHub-safe raw-data chunk bundles for math/code/medical train inputs

Data package materialization is driven by the manifests in `data/manifests/`.
The collaborator can now clone this repo, run `bash scripts/prepare_data_layout.sh` to restore the raw train inputs from
the checked-in chunk bundles, and then run the launch scripts. `python scripts/package_local_assets.py` remains the
faster refresh path on machines that already hold the canonical local datasets.
