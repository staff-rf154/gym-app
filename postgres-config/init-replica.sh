#!/bin/sh
set -eu

: "${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}"
REPLICATION_PASSWORD="${REPLICATION_PASSWORD:-$POSTGRES_PASSWORD}"
PGDATA="${PGDATA:-/var/lib/postgresql/data}"

until pg_isready -h postgres -p 5432 -U gym -d gym >/dev/null 2>&1; do
  sleep 1
done

export PGPASSWORD="$POSTGRES_PASSWORD"
if [ "$(psql -h postgres -p 5432 -U gym -d gym -tAc "SELECT 1 FROM pg_roles WHERE rolname='replicator'")" != "1" ]; then
  escaped_password=$(printf '%s' "$REPLICATION_PASSWORD" | sed "s/'/''/g")
  psql -h postgres -p 5432 -U gym -d gym -v ON_ERROR_STOP=1 \
    -c "CREATE ROLE replicator WITH REPLICATION LOGIN PASSWORD '$escaped_password'"
fi

mkdir -p "$PGDATA"
chown -R postgres:postgres "$PGDATA"
chmod 700 "$PGDATA"

if [ -z "$(ls -A "$PGDATA" 2>/dev/null || true)" ]; then
  export PGPASSWORD="$REPLICATION_PASSWORD"
  su-exec postgres pg_basebackup \
    -h postgres \
    -p 5432 \
    -U replicator \
    -D "$PGDATA" \
    -Fp \
    -Xs \
    -P

  escaped_password=$(printf '%s' "$REPLICATION_PASSWORD" | sed "s/'/''/g")
  {
    printf '\n'
    printf "primary_conninfo = 'host=postgres port=5432 user=replicator password=%s'\n" "$escaped_password"
  } >> "$PGDATA/postgresql.auto.conf"
  touch "$PGDATA/standby.signal"
  chown postgres:postgres "$PGDATA/standby.signal" "$PGDATA/postgresql.auto.conf"
fi

unset PGPASSWORD
exec su-exec postgres postgres \
  -c config_file=/etc/postgresql/postgresql.conf \
  -c hba_file=/etc/postgresql/pg_hba.conf
