# Collaborator Checklist

Use this checklist for short progress reports. Keep answers concrete: include paths, commands, and
 the latest completed phase.

## 1. Machine Ready

- [ ] GPU machine confirmed
- [ ] visible GPU count recorded
- [ ] free disk checked for model, data, checkpoints, and artifacts
- [ ] Python env created with `bash scripts/install_env.sh`
- [ ] `.venv` activated successfully

Report back:

- GPU type and count:
- free disk on checkpoint/artifact volume:
- chosen hardware env file:

## 2. Local Paths Chosen

- [ ] `MODEL_DIR` chosen
- [ ] `CHECKPOINT_ROOT` chosen
- [ ] `ARTIFACT_ROOT` chosen
- [ ] directories created successfully

Report back:

- `MODEL_DIR=`
- `CHECKPOINT_ROOT=`
- `ARTIFACT_ROOT=`

## 3. Base Model Downloaded

- [ ] Hugging Face model downloaded locally
- [ ] `MODEL_NAME` exported
- [ ] `TOKENIZER_MODEL_NAME` exported
- [ ] local model path loads successfully

Recommended model:

- `Qwen/Qwen2.5-7B-Instruct`

Report back:

- exact download command used:
- final local model path:

## 4. Raw Data Restore Passed

- [ ] `bash scripts/prepare_data_layout.sh` completed
- [ ] raw chunk restore succeeded
- [ ] asset validation succeeded

Report back:

- restored raw train files:
- any missing chunk or validation error:

## 5. Derived Data Materialized

- [ ] `bash scripts/materialize_all_derived_datasets.sh` completed
- [ ] math derived dataset present
- [ ] code derived dataset present
- [ ] medical derived dataset present

Report back:

- math dataset path:
- code dataset path:
- medical dataset path:

## 6. Main Experiment Stage 1

- [ ] `math` started or completed
- [ ] `code` started or completed
- [ ] methods include:
  - `sft`
  - `asft`
  - `sdft`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l12`

Report back:

- latest Stage 1 command:
- runs started:
- runs completed:
- latest checkpoint path:
- latest artifact path:

## 7. Main Experiment Stage 2

- [ ] `medical` started or completed
- [ ] methods include:
  - `sft`
  - `asft`
  - `sdft`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l12`

Report back:

- latest Stage 2 command:
- runs started:
- runs completed:
- latest checkpoint path:
- latest artifact path:

## 8. Ablation Stages

- [ ] 10k lambda sweep started or completed
- [ ] 10k partial-rate sweep started or completed

Report back:

- lambda sweep checkpoint root:
- lambda sweep artifact root:
- partial-rate checkpoint root:
- partial-rate artifact root:

## 9. Metrics And Eval Outputs

- [ ] training logs are being written
- [ ] GPU logs are being written for distill runs
- [ ] `metrics_history.jsonl` exists for distill runs
- [ ] eval outputs are being written under artifact dirs
- [ ] result collection can be run with `scripts/collect_results.py`

Report back:

- sample train log path:
- sample GPU log path:
- sample `metrics_history.jsonl` path:
- sample eval output path:

## 10. Current Status Summary

Use this exact compact format when reporting progress:

```text
Phase:
Hardware env:
Model path:
Checkpoint root:
Artifact root:
Latest successful command:
Latest completed run:
Latest checkpoint:
Latest metrics file:
Latest eval output:
Current blocker:
Next action:
```

## 11. Escalate Immediately If Any Of These Happen

- [ ] GPUs expected by the hardware env are not visible
- [ ] disk is too low for checkpoints or artifacts
- [ ] raw chunk restore fails
- [ ] materialization fails
- [ ] launcher exits before training begins
- [ ] no checkpoint is produced
- [ ] eval output is missing after a completed run

If blocked, report:

- failing command:
- last 30 log lines:
- suspected cause:
- exact file path of the failing log:

