#!/usr/bin/env bash
# Full local quality gate: format, analyze, tests (engine + app).
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== format =="
bash scripts/dart.sh format --output=none --set-exit-if-changed lib test packages/tint_engine tool

echo "== analyze app =="
flutter analyze

echo "== analyze engine =="
bash scripts/dart.sh analyze packages/tint_engine

echo "== engine tests =="
if find packages/tint_engine/test -name '*_test.dart' | grep -q .; then
  (cd packages/tint_engine && bash ../../scripts/dart.sh test)
else
  echo "(no engine tests yet)"
fi

echo "== app tests =="
if find test -name '*_test.dart' | grep -q .; then
  flutter test --exclude-tags golden
else
  echo "(no app tests yet)"
fi

echo "All checks passed."
