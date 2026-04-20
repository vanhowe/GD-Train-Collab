# Experiment Matrix

## Base Model
- `Qwen/Qwen3-4B`

## Domains
- `math`: NuminaMath 100k
- `code`: Code 100k source package, `95,719` currently usable after formatting and length filters
- `medical`: Medical QA 50k clean

## Primary Goal
- prioritize the full-data main experiments first
- keep the main GD-SDFT comparison narrow: `lambda in {0.6, 0.8, 1.2}`
- move the denser lambda study onto cheaper `math10k` / `code10k` runs with `partial_ratio=0.5`
- use the detailed 10k lambda grid: `lambda in {0.4, 0.6, 0.8, 1.0, 1.2, 1.4}`

## Main Experiment Methods
- `sft`
- `asft`
- `sdft`
- `gdsdft_l06`
- `gdsdft_l08`
- `gdsdft_l12`

## Execution Order
### Phase 1: Main Experiments First
- launch the full-data runs before any dense ablations
- stage order:
  - Stage 1: `math`, `code`
  - Stage 2: `medical`
- methods per domain:
  - `sft`
  - `asft`
  - `sdft`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l12`
- this phase is the paper-facing / primary comparison table

### Phase 2: Cheap Lambda Study on 10k
- run the denser lambda sweep only on:
  - `math10k`
  - `code10k`
- keep `partial_ratio=0.5` fixed
- methods:
  - `gdsdft_l04`
  - `gdsdft_l06`
  - `gdsdft_l08`
  - `gdsdft_l10`
  - `gdsdft_l12`
  - `gdsdft_l14`
- use this phase to answer:
  - whether `lambda=0.8` is near-optimal
  - whether performance is stable around the chosen operating point
  - whether math/code prefer different lambda regions
- this phase is an ablation, not the primary result table

### Phase 3: Partial-Rate Study on 10k
- keep the partial-rate sweep on:
  - `math10k`
  - `code10k`
- evaluate `partial_ratio in {0.25, 0.50, 0.75}`
- use `gdsdft_l08` as the anchor method unless explicitly overridden
- compare against `sft`, `asft`, and `sdft` at the baseline `partial_ratio=0.5`

## Recommended Run Order
1. kick off Stage 1 main experiments on `math` and `code`
2. when Stage 1 is stable, launch Stage 2 main experiments on `medical`
3. then run the `math10k` / `code10k` lambda study at fixed `partial_ratio=0.5`
4. after that, run the `math10k` / `code10k` partial-rate sweep
5. only expand the main-table lambda set if the 10k study shows a clear benefit away from `0.6 / 0.8 / 1.2`

## Sequence Limits
- max prompt length: `2048`
- max completion length: `4096`
- ASFT/SFT max total length: `6144`
- for the cheaper 10k ablations, use:
  - max prompt length: `1024`
  - max completion length: `1024`

## Checkpointing and Logging
- save every `50` optimizer steps
- keep latest checkpoints plus best-checkpoint summaries
- capture `trainer_state.json`, losses, learning rate, runtime, and eval metrics

## Planned Eval Sets
### Math
- `math500`
- `aime_2024`
- `numina_5k_test`

### Code
- `HumanEval`
- `MBPP`
- training source package: Magicoder-style JSONL bundled under `data/packages/code/train/code_100k_source.jsonl`

### Medical
- `MMLU-medical`
- `MedQA`
- `MedMCQA`
- clean-train snapshot: `74,261` candidates retained before sampling `50,000`
