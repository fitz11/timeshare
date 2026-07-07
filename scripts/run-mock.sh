#!/usr/bin/env bash
#
# Run the app with mock data providers in Chrome.
#
# Usage: ./scripts/run-mock.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# The runnable Flutter app lives in the app/ workspace member.
cd "$PROJECT_DIR/app"

flutter run -t lib/main_mock.dart -d chrome --wasm
