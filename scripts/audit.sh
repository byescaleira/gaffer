#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
if ! grep -q '"GafferAudit"' "$project_root/GafferKit/Package.swift"; then
  echo "Skipping the data audit: GafferKit has no GafferAudit target yet (recipe in the byescaleira-sdd tooling-and-ci.md)."
  exit 0
fi
swift build -c release --package-path "$project_root/GafferKit" --product GafferAudit
"$project_root/GafferKit/.build/release/GafferAudit" check
