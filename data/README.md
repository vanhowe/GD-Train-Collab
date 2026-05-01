# Data Layout

This collaborator repo intentionally does not bundle the large training datasets under `data/derived/`.
The raw train JSONL files are instead stored as GitHub-safe chunk bundles under `data/github_chunks/`
and restored into `data/packages/*/train` on demand.

Included here:
- `data/manifests/` asset manifests
- `data/github_chunks/` raw train bundle parts for math/code/medical
- small math eval datasets under `data/packages/math/eval`
- code eval datasets under `data/packages/code/eval`
- ASFT-aligned math benchmark JSONL files under `data/asft_math_data/eval_data`
- medical eval JSONL files under `data/packages/medical/eval`

Expected local large-data layout on a training machine:
- `data/packages/math/train/...`
- `data/packages/code/train/...`
- `data/packages/medical/train/...`
- `data/derived/math_dual_100k/...`
- `data/derived/code_100k/...`
- `data/derived/medical_clean_50k/...`

To rebuild or validate local assets, use:
- `bash scripts/prepare_data_layout.sh`
- `python scripts/validate_assets.py`
- `python scripts/package_local_assets.py`
- `python scripts/restore_github_chunks.py`

Validated fresh-clone path:
- clone the GitHub repo
- run `bash scripts/prepare_data_layout.sh`
- then run the 10k materialization scripts, e.g. `bash scripts/materialize_math_10k.sh`
- for code, prefer a local tokenizer path such as `/root/autodl-tmp/qwen2.5-7b-instruct`

What GitHub now carries directly:
- all code/config/docs
- math eval datasets, code eval datasets, and medical eval JSONL files
- raw math/code/medical train inputs as chunk files that are each kept below the GitHub hard per-file limit

What still stays local:
- `data/derived/**` materialized training datasets
- checkpoints, artifacts, and report bundles
