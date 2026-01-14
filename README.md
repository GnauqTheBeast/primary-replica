# PostgreSQL Primary-Replica (Master-Slave) Setup

This setup creates a PostgreSQL 15 primary-replica architecture using Docker Compose.

## Architecture

- **Primary (Master)**: Port 5432, read-write operations
- **Replica (Slave)**: Port 5433, read-only operations
- **Replication Type**: Streaming replication with WAL

## Quick Start

### 1. Start the setup

```bash
docker compose up -d
```

This will:
- Start the primary PostgreSQL server
- Wait for primary to be healthy
- Initialize replica with data from primary using pg_basebackup
- Start streaming replication

### 2. Verify the setup

Check container status:
```bash
docker compose ps
```

View logs:
```bash
# Primary logs
docker logs pg-primary

# Replica logs
docker logs pg-replica
```

### 3. Test replication

Connect to primary and create test data:
```bash
docker exec -it pg-primary psql -U postgres -d demo -c "CREATE TABLE test (id SERIAL PRIMARY KEY, data TEXT);"
docker exec -it pg-primary psql -U postgres -d demo -c "INSERT INTO test (data) VALUES ('Hello from primary');"
```

Verify data replicated to replica:
```bash
docker exec -it pg-replica psql -U postgres -d demo -c "SELECT * FROM test;"
```

Check replication status on primary:
```bash
docker exec -it pg-primary psql -U postgres -c "SELECT * FROM pg_stat_replication;"
```

Check replication status on replica:
```bash
docker exec -it pg-replica psql -U postgres -c "SELECT * FROM pg_stat_wal_receiver;"
```

### 4. Stop the setup

```bash
docker compose down
```

To remove volumes (will delete all data):
```bash
docker compose down -v
```

## Connection Details

**Primary:**
- Host: localhost
- Port: 5432
- User: postgres
- Password: postgres
- Database: demo

**Replica:**
- Host: localhost
- Port: 5433
- User: postgres
- Password: postgres
- Database: demo
- Mode: Read-only

## Configuration Files

### Primary
- `primary/postgresql.conf` - PostgreSQL configuration
  - `wal_level = replica` - Enable WAL for replication
  - `max_wal_senders = 10` - Max replication connections
  - `max_replication_slots = 10` - Max replication slots
- `primary/pg_hba.conf` - Client authentication
  - Allows replication connections from any host

### Replica
- `replica/postgresql.conf` - PostgreSQL configuration
  - `hot_standby = on` - Allow read queries
  - `primary_conninfo` - Connection string to primary
  - `promote_trigger_file` - File to promote replica to primary
- `replica/init.sh` - Initialization script (reference only, logic in docker compose)

## Failover

To manually promote replica to primary:

```bash
# Method 1: Create trigger file
docker exec -it pg-replica touch /tmp/promote_to_primary

# Method 2: Use pg_ctl
docker exec -it pg-replica pg_ctl promote -D /var/lib/postgresql/data
```

After promotion, update your application to point to the new primary (port 5433).

## Troubleshooting

### Replica not connecting

Check primary logs for authentication issues:
```bash
docker logs pg-primary | grep -i replication
```

### Replication lag

Check lag on primary:
```bash
docker exec -it pg-primary psql -U postgres -c "SELECT client_addr, state, sync_state, pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), sent_lsn)) AS lag FROM pg_stat_replication;"
```

### Reset and reinitialize

```bash
docker compose down -v
docker compose up -d
```

## Notes

- The replica uses streaming replication with WAL archiving disabled
- `pg_basebackup` with `-R` flag automatically creates `standby.signal` and connection info
- Both servers use `trust` authentication for replication (for development only)
- For production, consider using SSL and proper authentication methods
