# Dual-GPU Validation Plan

This plan validates the new 10k partial-rate sweep setup and the expanded metric logging on a 2-GPU machine.

## Goal

Verify that the repo can:
- materialize `math10k` and `code10k` partial-view datasets,
- launch 2-GPU smoke-training runs for `sft`, `asft`, `sdft`, and `gdsdft_l08`,
- write the new training metrics to `metrics_history.jsonl`,
- run evaluation and result collection,
- clean up checkpoints after validation.

## Recommended Validation Scope

Use the real `10k` datasets but keep training cheap:
- `MAX_STEPS=2`
- `SAVE_STEPS=2`
- `SAVE_TOTAL_LIMIT=1`
- `REPORT_TO=none`

This validates control flow, logging, checkpointing, and evaluation without paying the cost of a full experiment.

## Expected Outputs

For each smoke run, expect:
- a checkpoint directory under the temporary validation root,
- `trainer_state.json`,
- `metrics_history.jsonl`,
- training log under the artifact root,
- eval outputs under `artifacts/<run_name>/evals`,
- aggregated CSV from `scripts/collect_results.py`.

The `metrics_history.jsonl` file should contain fields such as:
- `loss`
- `grad_norm`
- `entropy`
- `teacher_entropy`
- `entropy_gap`
- `overlap_ratio`
- `overlap_token_advantage`
- `prompt/mean_length`
- `completion/mean_length`
- `tokens_per_sec`
- `wall_time_sec`
- `privileged_belief_shift`
- `residual_uptake`
- `residual_capture_ratio`
- `anchor_drift_to_partial`

## Cleanup Policy

Run validation inside a temporary root and delete it after confirming the summary CSV and logs are saved elsewhere.

Recommended temporary root:
- `/tmp/dualsdft_collab_validate`

## Ready-to-Send Operator Prompt

Copy the block below to the other machine/operator:

```text
You are validating the DualSDFT collaborator repo on a 2-GPU machine.

Repo path:
/root/DualSDFT-collab

Your task is to run a 2-GPU smoke validation for the new 10k partial-rate sweep and the added training metrics.

Validation goals:
1. Confirm math/code 10k dataset materialization works for partial rates 0.25 / 0.50 / 0.75.
2. Confirm 2-GPU smoke training launches for sft / asft / sdft / gdsdft_l08.
3. Confirm training writes metrics_history.jsonl and that it contains the new fields.
4. Confirm evaluation runs and scripts/collect_results.py produces a summary CSV.
5. After validation completes and artifacts are copied out, delete the temporary validation checkpoints/artifacts.

Please execute the following exactly, and report back:
- what passed,
- what failed,
- the exact failing command if anything breaks,
- the path to the collected summary CSV,
- 5-10 example metric keys found in metrics_history.jsonl,
- confirmation that temporary checkpoints were deleted at the end.

Commands:

cd /root/DualSDFT-collab

export VALIDATE_ROOT=/tmp/dualsdft_collab_validate
export DERIVED_ROOT=$VALIDATE_ROOT/derived
export CHECKPOINT_ROOT=$VALIDATE_ROOT/checkpoints
export ARTIFACT_ROOT=$VALIDATE_ROOT/artifacts
export HARDWARE_ENV=/root/DualSDFT-collab/configs/hardware/a800x2.env
export DOMAINS="math code"
export PARTIAL_RATES="0.25 0.50 0.75"
export BASELINE_PARTIAL_RATIO=0.50
export BASELINE_METHODS="sft asft sdft"
export SWEEP_METHOD="gdsdft_l08"
export LIMIT=10000
export MAX_PROMPT_LENGTH_OVERRIDE=1024
export MAX_COMPLETION_LENGTH_OVERRIDE=1024
export MAX_SFT_LENGTH_OVERRIDE=2048
export MAX_STEPS=2
export NUM_TRAIN_EPOCHS=1
export SAVE_STEPS=2
export SAVE_TOTAL_LIMIT=1
export REPORT_TO=none
export WANDB_MODE=offline

python -m py_compile distil_trainer.py scripts/collect_results.py scripts/subset_jsonl.py

bash scripts/launch_10k_partial_rate_sweep.sh

python scripts/collect_results.py \
  --root /root/DualSDFT-collab \
  --checkpoint-root $CHECKPOINT_ROOT \
  --artifact-root $ARTIFACT_ROOT \
  --output $VALIDATE_ROOT/collect_results.csv

echo "=== Sample metrics_history entries ==="
find $CHECKPOINT_ROOT -name metrics_history.jsonl | head -n 2 | while read f; do
  echo "--- $f"
  head -n 2 "$f"
done

echo "=== Validation tree ==="
find $VALIDATE_ROOT -maxdepth 3 -type f | sort | sed -n '1,200p'

# If the validation succeeded, keep the summary CSV and logs for reporting,
# then delete temporary checkpoints/artifacts/derived data.
mkdir -p $VALIDATE_ROOT/report_bundle
cp $VALIDATE_ROOT/collect_results.csv $VALIDATE_ROOT/report_bundle/
find $ARTIFACT_ROOT -maxdepth 2 -type f \\( -name "*.log" -o -name "*.csv" -o -name "eval_results.json" \\) -exec cp --parents {} $VALIDATE_ROOT/report_bundle/ \\; || true

rm -rf $CHECKPOINT_ROOT $ARTIFACT_ROOT $DERIVED_ROOT

echo "=== Cleanup check ==="
for path in "$CHECKPOINT_ROOT" "$ARTIFACT_ROOT" "$DERIVED_ROOT"; do
  if [ -e "$path" ]; then
    echo "NOT_DELETED $path"
  else
    echo "DELETED $path"
  fi
done

Important:
- Do not delete /root/DualSDFT-collab itself.
- Only delete the temporary validation directories rooted at $VALIDATE_ROOT.
- If training fails, stop before cleanup and report the exact error.
```
