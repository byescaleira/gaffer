#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
formatter="$(xcrun --find swift-format)"

case "${1:-}" in
  "")
    arguments=(format --in-place)
    ;;
  --check)
    arguments=(lint --strict)
    ;;
  *)
    echo "Usage: scripts/format.sh [--check]" >&2
    exit 2
    ;;
esac

paths=()
for path in \
  "$project_root/Gaffer/Gaffer" \
  "$project_root/Gaffer/Shared" \
  "$project_root/Gaffer/GafferWidgets" \
  "$project_root/Gaffer/GafferUITests" \
  "$project_root/Gaffer/GafferStoreTests" \
  "$project_root/GafferKit/Sources" \
  "$project_root/GafferKit/Tests" \
  "$project_root/GafferKit/Package.swift"; do
  [[ -e "$path" ]] && paths+=("$path")
done

"$formatter" "${arguments[@]}" \
  --configuration "$project_root/.swift-format" --recursive --parallel "${paths[@]}"
