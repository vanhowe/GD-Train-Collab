# Data Layout

This collaborator repo intentionally does not bundle the large training datasets under `data/derived/` or the full
raw training packages under `data/packages/*/train` because they exceed normal GitHub limits.

Included here:
- `data/manifests/` asset manifests
- small math eval datasets under `data/packages/math/eval`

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
