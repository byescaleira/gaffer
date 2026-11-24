#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
label="${1:?usage: scripts/ui-matrix.sh <label> <destination> [posture]}"
destination="${2:?usage: scripts/ui-matrix.sh <label> <destination> [posture]}"
posture="${3:-flat}"
output="${GAFFER_UI_EVIDENCE:-$project_root/docs/evidence/ui}/$label"
export GAFFER_BUILD_ROOT="${GAFFER_BUILD_ROOT:-$HOME/Library/Developer/GafferBuild}"
export GAFFER_TEST_DESTINATION="$destination"
export TEST_RUNNER_GAFFER_POSTURE="$posture"
status=0
log="$(mktemp)"
"$project_root/scripts/ui-test.sh" -only-testing:GafferUITests/CameraLayoutTests \
  -only-testing:GafferUITests/MacWindowTests >"$log" 2>&1 || status=$?
captures="$(sed -n 's/^Captures: //p' "$log" | tail -1)"
grep -E "error:|failed|passed|Test Case|XCTAssert" "$log" | grep -v "^$" | tail -40 || true
if [[ -n "$captures" && -d "$captures" ]]; then
  rm -rf "$output"
  mkdir -p "$output"
  find "$captures" -name "*.png" -exec cp {} "$output/" \;
  python3 - "$captures" "$output" <<'PY'
import json, os, shutil, sys
captures, output = sys.argv[1], sys.argv[2]
manifest = os.path.join(captures, "manifest.json")
if os.path.exists(manifest):
    for test in json.load(open(manifest)):
        for item in test.get("attachments", []):
            source = os.path.join(captures, item["exportedFileName"])
            name = item.get("suggestedHumanReadableName", item["exportedFileName"])
            if os.path.exists(source):
                shutil.copy(source, os.path.join(output, name.split("_0_")[0] + ".png"))
PY
  find "$output" -name "*-*-*-*.png" -o -name "mac-*.png" | sort
fi
rm -f "$log"
exit "$status"
