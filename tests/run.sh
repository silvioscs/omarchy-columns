#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/Google Drive/Contratos/Geonav/nível 4" "$fixture/Empty" "$fixture/Tall"
touch "$fixture/Google Drive/Contratos/Geonav/nível 4/documento.txt" "$fixture/<b>literal.txt"
for i in {00..39}; do touch "$fixture/Tall/row-$i.txt"; done
# Quickshell's core plugin is linked into its executable, not qmltestrunner.
# Replace only env(), which the browser uses to obtain its starting directory.
mkdir -p "$fixture/.imports/Quickshell"
echo 'module Quickshell
singleton Quickshell 1.0 Quickshell.qml' > "$fixture/.imports/Quickshell/qmldir"
cat > "$fixture/.imports/Quickshell/Quickshell.qml" <<EOF
pragma Singleton
import QtQuick
QtObject { function env(name) { return "$fixture" } }
EOF
QT_QPA_PLATFORM=offscreen \
  /usr/lib/qt6/bin/qmltestrunner -input tests -import tests/imports -import "$fixture/.imports" "$@"
