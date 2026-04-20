#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
MANIFEST="$ROOT_DIR/data/manifests/assets.json"
python "$ROOT_DIR/scripts/validate_assets.py" --manifest "$MANIFEST" --root "$ROOT_DIR"
