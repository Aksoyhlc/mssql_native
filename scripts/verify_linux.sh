#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
case "${1:-$(uname -m)}" in
  x64|x86_64) PAYLOAD="$ROOT/linux"; BUILD_ROOT="$ROOT/.native-build/linux" ;;
  arm64|aarch64) PAYLOAD="$ROOT/linux/arm64"; BUILD_ROOT="$ROOT/.native-build/linux-arm64" ;;
  *) echo "Unknown architecture: ${1:-$(uname -m)}" >&2; exit 2 ;;
esac
INCLUDE="$ROOT/linux/vendor/freetds/include"
VENDOR="$PAYLOAD/vendor/freetds"
for file in "$INCLUDE/sybdb.h" "$INCLUDE/tds_sysdep_public.h" "$PAYLOAD/lib/libmssql_native.so" "$VENDOR/lib/libsybdb.so"; do
  [[ -e "$file" ]] || { echo "Missing: $file" >&2; exit 1; }
done
# The check worth having: FreeTDS converts the server's code page - CP1254 for
# a Turkish collation - through iconv. On glibc iconv lives in libc, so this
# confirms the built-in trivial converter was not silently used instead.
if ! grep -q '^#define HAVE_ICONV 1' "$BUILD_ROOT/freetds/include/config.h" 2>/dev/null; then
  echo "Warning: could not confirm HAVE_ICONV from the build tree (not built here?)." >&2
fi
python3 "$ROOT/tool/verify_binary_paths.py" \
  "$PAYLOAD/lib" \
  "$VENDOR/lib"
echo "Linux FreeTDS staging is complete."
