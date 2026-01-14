#!/bin/bash
set -e

echo "Checking if PostgreSQL data directory is initialized..."

if [ ! -s "$PGDATA/PG_VERSION" ]; then
  echo "Data directory is empty. Waiting for primary server..."

  until pg_isready -h primary -p 5432 -U postgres; do
    echo "Waiting for primary to be ready..."
    sleep 2
  done

  echo "Primary is ready. Starting base backup..."

  PGPASSWORD=postgres pg_basebackup \
    -h primary \
    -D "$PGDATA" \
    -U postgres \
    -Fp \
    -Xs \
    -P \
    -R

  echo "Base backup completed successfully."

  # Additional configuration if needed
  echo "primary_conninfo = 'host=primary port=5432 user=postgres password=postgres'" >> "$PGDATA/postgresql.auto.conf"

  echo "Replica setup complete."
else
  echo "Data directory already initialized, skipping base backup."
fi