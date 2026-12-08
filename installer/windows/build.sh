#!/usr/bin/env bash
# Membuat installer Windows (Setup .exe) BOSS Laundry dari macOS/Linux.
#
# Kebutuhan: Maven, curl, unzip, python3 + Pillow, NSIS (brew install makensis).
# Hasil:     target/windows/BossLaundry-Setup-<versi>.exe
#
# Konfigurasi database: bila db.properties atau .env ada di folder project,
# file itu ikut dibundel ke installer supaya aplikasi langsung bisa konek.
# Set INCLUDE_DB_CONFIG=0 untuk membuat installer tanpa kredensial.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

JRE_MAJOR=21
INCLUDE_DB_CONFIG="${INCLUDE_DB_CONFIG:-1}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/bosslaundry"
OUT_DIR="$ROOT/target/windows"
APP_DIR="$OUT_DIR/app"

MAKENSIS="$(command -v makensis || true)"
if [[ -z "$MAKENSIS" ]] && command -v brew >/dev/null; then
  CAND="$(brew --prefix makensis 2>/dev/null)/bin/makensis"
  [[ -x "$CAND" ]] && MAKENSIS="$CAND"
fi
[[ -n "$MAKENSIS" ]] || { echo "makensis tidak ditemukan. Install: brew install makensis" >&2; exit 1; }

VERSION="$(sed -n 's:.*<version>\(.*\)</version>.*:\1:p' pom.xml | head -1)"
APP_VERSION="${VERSION%-SNAPSHOT}"
IFS=. read -r V1 V2 V3 _ <<<"$APP_VERSION.0.0.0"
APP_VERSION_NUM="${V1:-1}.${V2:-0}.${V3:-0}.0"

echo "==> Build JAR (mvn clean package)"
mvn -q clean package -DskipTests
JAR="$(ls target/BossLaundry-*.jar | grep -v '/original-' | head -1)"
[[ -f "$JAR" ]] || { echo "JAR hasil build tidak ditemukan." >&2; exit 1; }

echo "==> Siapkan Java runtime Windows x64 (Temurin $JRE_MAJOR JRE)"
mkdir -p "$CACHE_DIR"
META="$(curl -fsSL "https://api.adoptium.net/v3/assets/latest/$JRE_MAJOR/hotspot?architecture=x64&image_type=jre&os=windows&vendor=eclipse")"
read -r JRE_NAME JRE_SHA JRE_URL < <(python3 -c '
import json, sys
p = json.loads(sys.argv[1])[0]["binary"]["package"]
print(p["name"], p["checksum"], p["link"])' "$META")
JRE_ZIP="$CACHE_DIR/$JRE_NAME"
if [[ ! -f "$JRE_ZIP" ]] || ! echo "$JRE_SHA  $JRE_ZIP" | shasum -a 256 -c - >/dev/null 2>&1; then
  echo "    download $JRE_NAME"
  curl -fL --progress-bar -o "$JRE_ZIP.part" "$JRE_URL"
  mv "$JRE_ZIP.part" "$JRE_ZIP"
fi
echo "$JRE_SHA  $JRE_ZIP" | shasum -a 256 -c - >/dev/null || { echo "Checksum JRE tidak cocok." >&2; exit 1; }

echo "==> Susun folder aplikasi"
mkdir -p "$APP_DIR"
TMP_JRE="$OUT_DIR/jre-unzip"
mkdir -p "$TMP_JRE"
unzip -q "$JRE_ZIP" -d "$TMP_JRE"
mv "$TMP_JRE"/*/ "$APP_DIR/runtime"
rmdir "$TMP_JRE"
[[ -f "$APP_DIR/runtime/bin/javaw.exe" ]] || { echo "javaw.exe tidak ada di runtime." >&2; exit 1; }

cp "$JAR" "$APP_DIR/BossLaundry.jar"
cp db.properties.example "$APP_DIR/"

python3 - "$ROOT/src/main/resources/image/logo.png" "$APP_DIR/BossLaundry.ico" <<'PY'
import sys
from PIL import Image
src = Image.open(sys.argv[1]).convert("RGBA")
side = max(src.size)
canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
canvas.paste(src, ((side - src.width) // 2, (side - src.height) // 2))
canvas.resize((256, 256), Image.LANCZOS).save(
    sys.argv[2], sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
PY

if [[ "$INCLUDE_DB_CONFIG" == "1" ]]; then
  for f in db.properties .env; do
    if [[ -f "$f" ]]; then
      cp "$f" "$APP_DIR/"
      echo "    PERINGATAN: $f (berisi kredensial database) ikut dibundel ke installer."
    fi
  done
fi

APP_SIZE_KB="$(du -sk "$APP_DIR" | cut -f1)"
OUT_FILE="$OUT_DIR/BossLaundry-Setup-$APP_VERSION.exe"

echo "==> Compile installer (NSIS)"
"$MAKENSIS" -V2 \
  -DAPP_DIR="$APP_DIR" \
  -DOUT_FILE="$OUT_FILE" \
  -DAPP_VERSION="$APP_VERSION" \
  -DAPP_VERSION_NUM="$APP_VERSION_NUM" \
  -DAPP_SIZE_KB="$APP_SIZE_KB" \
  "$ROOT/installer/windows/BossLaundry.nsi"

echo
echo "Selesai: $OUT_FILE ($(du -h "$OUT_FILE" | cut -f1))"
