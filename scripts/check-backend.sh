#!/usr/bin/env bash
set -euo pipefail

SETTINGS_FILE="${1:-$HOME/Library/Group Containers/group.com.docker/settings-store.json}"

python3 - "$SETTINGS_FILE" <<'PY'
import json
import sys
from pathlib import Path

path = Path(sys.argv[1])
if not path.exists():
    print(f"settings file not found: {path}")
    sys.exit(1)

with path.open("r", encoding="utf-8") as f:
    data = json.load(f)

keys = [
    "UseVirtualizationFrameworkVirtioFS",
    "UseGrpcfuse",
    "useVirtualizationFrameworkRosetta",
]
for key in keys:
    print(f"{key}={data.get(key)}")
PY
