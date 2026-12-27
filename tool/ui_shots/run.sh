#!/bin/sh
# Renders the App UI screens (with data and empty) into docs/ui/shots/.
# Usage: sh tool/ui_shots/run.sh
set -e
cd "$(dirname "$0")/../.."
rm -rf tool/ui_shots/out
flutter test tool/ui_shots --update-goldens
mkdir -p docs/ui/shots
for f in tool/ui_shots/out/*.png; do
  sips -Z 900 "$f" --out "docs/ui/shots/$(basename "$f")" >/dev/null
done
rm -rf tool/ui_shots/out
echo "Wrote $(ls docs/ui/shots | wc -l) screenshots to docs/ui/shots/"
