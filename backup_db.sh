#!/usr/bin/env bash
# =====================================================================
# BOSS LAUNDRY - Backup database Supabase (PostgreSQL) ke berkas .sql
# ---------------------------------------------------------------------
# Membaca koneksi dari .env (key "url" format JDBC, atau key terpisah
# host/port/database/user + password), lalu menjalankan pg_dump.
# Kredensial TIDAK pernah dicetak ke layar.
#
# Jalankan:  ./backup_db.sh
# Hasil:     backup/bozzlaundry_YYYYmmdd_HHMMSS.sql
# =====================================================================
set -euo pipefail
cd "$(dirname "$0")"

ENV_FILE=".env"
[ -f "$ENV_FILE" ] || { echo "File .env tidak ditemukan."; exit 1; }

val() { # ambil value sebuah key dari .env (buang 'export', prefix db., kutip)
  grep -E "^[[:space:]]*(export[[:space:]]+)?(db\.)?$1=" "$ENV_FILE" | head -1 \
    | sed -E "s/^[[:space:]]*(export[[:space:]]+)?(db\.)?$1=//; s/^\"//; s/\"$//; s/^'//; s/'$//"
}
qparam() { # ambil parameter dari query string URL
  printf '%s' "$1" | tr '&' '\n' | grep -E "^$2=" | head -1 | sed -E "s/^$2=//"
}

URL="$(val url || true)"

HOST=""; PORT=""; DB=""; USER=""; PASS=""; SSL=""
if [ -n "${URL:-}" ]; then
  U="${URL#jdbc:}"                 # buang prefix jdbc:
  BASE="${U%%\?*}"                 # bagian sebelum ?
  QUERY=""; [ "$U" != "$BASE" ] && QUERY="${U#*\?}"
  HPD="${BASE#postgresql://}"; HPD="${HPD#postgres://}"
  HOSTPORT="${HPD%%/*}"
  DB="${HPD#*/}"; [ "$DB" = "$HPD" ] && DB=""
  HOST="${HOSTPORT%%:*}"
  PORT="${HOSTPORT##*:}"; [ "$PORT" = "$HOSTPORT" ] && PORT=""
  if [ -n "$QUERY" ]; then
    USER="$(qparam "$QUERY" user || true)"
    PASS="$(qparam "$QUERY" password || true)"
    SSL="$(qparam "$QUERY" sslmode || true)"
  fi
fi

# Lengkapi dari key terpisah bila ada.
[ -z "$HOST" ] && HOST="$(val host || true)"
[ -z "$PORT" ] && PORT="$(val port || true)"
[ -z "$DB" ]   && DB="$(val database || true)"
[ -z "$USER" ] && USER="$(val user || true)"
[ -z "$PASS" ] && PASS="$(val password || true)"
[ -z "$SSL" ]  && SSL="$(val sslmode || true)"
: "${PORT:=5432}"; : "${DB:=postgres}"; : "${SSL:=require}"

if [ -z "$HOST" ] || [ -z "$USER" ] || [ -z "$PASS" ]; then
  echo "Konfigurasi koneksi tidak lengkap (host/user/password)."; exit 1
fi

mkdir -p backup
OUT="backup/bozzlaundry_$(date +%Y%m%d_%H%M%S).sql"

export PGPASSWORD="$PASS"
export PGSSLMODE="$SSL"
export PGCONNECT_TIMEOUT=15

echo "Membuat backup dari $HOST:$PORT/$DB (schema public) ..."
attempt=1; max=4
until pg_dump --host="$HOST" --port="$PORT" --username="$USER" --dbname="$DB" \
        --schema=public --no-owner --no-privileges \
        --clean --if-exists --quote-all-identifiers \
        --file="$OUT"
do
  if [ "$attempt" -ge "$max" ]; then
    echo "Backup gagal setelah $attempt percobaan."; exit 1
  fi
  echo "Percobaan $attempt gagal (koneksi), mencoba lagi..."
  attempt=$((attempt+1)); sleep 3
done

echo "Backup berhasil: $OUT"
ls -lh "$OUT"
