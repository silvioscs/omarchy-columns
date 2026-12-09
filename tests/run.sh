#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py' -v
mkdir -p "$fixture/Google Drive/Contratos/Geonav/nível #4" "$fixture/Empty" "$fixture/Large"
touch "$fixture/Google Drive/Contratos/Geonav/nível #4/documento.txt" "$fixture/<b>literal.txt"
python3 - "$fixture/Large" <<'PY'
import pathlib,sys
root=pathlib.Path(sys.argv[1])
for i in range(10000): (root / f"row-{i:05}.txt").touch()
PY
# An offscreen test config runs the real Quickshell Process and Python helper.
# Only the Omarchy host surface/theme and desktop launch command are doubles.
mkdir -p "$fixture/.harness/Plugin"
cp -r tests/imports/qs/Commons tests/imports/qs/Ui "$fixture/.harness/"
cp tests/browser-harness.qml "$fixture/.harness/shell.qml"
cp ./*.qml list-directory.py "$fixture/.harness/Plugin/"
COLUMNS_TEST_ROOT="$fixture" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  timeout 40 quickshell -p "$fixture/.harness" --no-color >"$fixture/test.log" 2>&1
cat "$fixture/test.log"
grep -q 'COLUMNS_TEST_PASS' "$fixture/test.log"
! grep -Eq 'COLUMNS_TEST_FAIL|WARN scene:|ERROR' "$fixture/test.log"
