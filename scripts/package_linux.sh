#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
case "$(uname -m)" in
  x86_64) ARCH=x64 ;;
  aarch64) ARCH=arm64 ;;
  *) echo "Unsupported machine: $(uname -m)" >&2; exit 2 ;;
esac
DESTINATION="${1:-$ROOT/dist/mssql_native_linux_$ARCH.zip}"
"$ROOT/scripts/build_linux.sh"
BUNDLE="$ROOT/example/build/linux/$ARCH/release/bundle"
[[ -d "$BUNDLE" ]] || { echo "Release bundle not found: $BUNDLE" >&2; exit 1; }
mkdir -p "$(dirname "$DESTINATION")"
rm -f "$DESTINATION"
(cd "$BUNDLE" && zip -qr "$DESTINATION" .)
echo "Created $DESTINATION"
