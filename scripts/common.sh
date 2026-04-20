#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export ROOT_DIR

load_env_stack() {
  local hardware_env="$1"
  local base_env="$2"
  local domain_env="$3"
  local method_env="$4"
  # shellcheck disable=SC1090
  source "$hardware_env"
  # shellcheck disable=SC1090
  source "$base_env"
  # shellcheck disable=SC1090
  source "$domain_env"
  # shellcheck disable=SC1090
  source "$method_env"
}

latest_checkpoint() {
  local run_dir="$1"
  find "$run_dir" -maxdepth 1 -type d -name 'checkpoint-*' | sort -V | tail -n 1
}

prepare_eval_model() {
  local checkpoint_dir="$1"
  local export_dir="$2"

  if [[ ! -d "$checkpoint_dir" ]]; then
    echo "$checkpoint_dir"
    return 0
  fi

  local sharded_dir="$checkpoint_dir/pytorch_model_fsdp_0"
  if [[ ! -d "$sharded_dir" ]]; then
    echo "$checkpoint_dir"
    return 0
  fi

  mkdir -p "$export_dir"
  if [[ ! -f "$export_dir/model.safetensors" && ! -f "$export_dir/pytorch_model.bin" ]]; then
    echo "[fsdp-export] merging sharded checkpoint $sharded_dir -> $export_dir" >&2
    python -m accelerate.commands.merge "$sharded_dir" "$export_dir" >&2
  else
    echo "[fsdp-export] reusing existing merged weights in $export_dir" >&2
  fi

  local pattern
  for pattern in \
    config.json \
    generation_config.json \
    tokenizer.json \
    tokenizer_config.json \
    special_tokens_map.json \
    added_tokens.json \
    merges.txt \
    vocab.json \
    chat_template.jinja \
    preprocessor_config.json \
    README.md; do
    if [[ -f "$checkpoint_dir/$pattern" && ! -f "$export_dir/$pattern" ]]; then
      cp "$checkpoint_dir/$pattern" "$export_dir/$pattern"
    fi
  done

  echo "$export_dir"
}

timestamp_utc() {
  date -u +%Y%m%d_%H%M%S
}
