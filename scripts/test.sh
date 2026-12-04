#!/usr/bin/env bash
# Runs `terraform test` in every module that has a tests directory.
# Providers are mocked, so no cloud credentials are needed.
#
# Usage:
#   scripts/test.sh                  # all modules
#   scripts/test.sh ecr-repository   # named modules only

set -euo pipefail

cd "$(dirname "$0")/.."

# Share provider downloads between modules instead of fetching one copy each.
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$HOME/.terraform.d/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"
export TF_IN_AUTOMATION=1

if [ "$#" -gt 0 ]; then
  modules=("$@")
else
  modules=()
  for dir in */tests; do
    [ -d "$dir" ] && modules+=("${dir%/tests}")
  done
fi

if [ "${#modules[@]}" -eq 0 ]; then
  echo "No modules with a tests directory were found." >&2
  exit 1
fi

failed=()

for module in "${modules[@]}"; do
  module="${module%/}"
  echo "==> $module"

  if (cd "$module" && terraform init -backend=false -input=false -no-color >/dev/null && terraform test -no-color); then
    :
  else
    failed+=("$module")
  fi
done

echo
echo "Tested ${#modules[@]} module(s)."

if [ "${#failed[@]}" -gt 0 ]; then
  echo "Failed: ${failed[*]}" >&2
  exit 1
fi

echo "All module tests passed."
