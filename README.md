# Small Business Library Database – High Availability Design

A practical MySQL 8.0 high-availability (HA) design for a small library system. It documents a primary/replica topology, replication monitoring, controlled failover, and scheduled backups.

## Project contents

- [`docs/HA_Design.md`](docs/HA_Design.md) – concise HA design document (the main deliverable).
- [`docs/Failover_Runbook.md`](docs/Failover_Runbook.md) – operator checklist for planned and unplanned failover.
- [`config/primary.cnf.example`](config/primary.cnf.example) – primary server configuration example.
- [`config/replica.cnf.example`](config/replica.cnf.example) – replica server configuration example.
- [`sql/replication_setup.sql`](sql/replication_setup.sql) – SQL statements for creating a replication user and checking status.
- [`scripts/backup.sh`](scripts/backup.sh) – timestamped logical backup with compression.
- [`scripts/retention.sh`](scripts/retention.sh) – example backup retention cleanup.
- [`scripts/check_replication.sh`](scripts/check_replication.sh) – replication health and lag check.

## Architecture

```text
                  Library application
                          |
                    DB endpoint / VIP
                          |
                +---------v---------+
                | PRIMARY (R/W)     |
                | MySQL 8.0         |
                +---------+---------+
                          |
                 asynchronous GTID
                    replication
                          |
                +---------v---------+
                | REPLICA (R/O)     |
                | MySQL 8.0         |
                +-------------------+

                +-------------------+
                | BACKUP SERVER     |
                | encrypted dumps   |
                | separate storage  |
                +-------------------+
                    ^          ^
                    | scheduled|
                    +-- backup-+
```

The application writes to the primary. The replica is kept current using asynchronous GTID-based replication and can be promoted if the primary is unavailable. Backups are stored separately from both database servers.

## Quick start / adaptation

1. Provision three hosts or VMs on a private network and install the same supported MySQL 8.0 minor release.
2. Assign unique `server-id` values and configure binary logging on the primary; configure relay logging and read-only mode on the replica.
3. Create a dedicated replication account using `sql/replication_setup.sql`, take a consistent initial backup, restore it to the replica, then configure GTID auto-positioning.
4. Run `scripts/check_replication.sh` on the replica with credentials supplied through environment variables or a protected option file.
5. Schedule `scripts/backup.sh` on the primary or a designated backup host. Store output on separate encrypted storage and test restores regularly.

> These are templates, not production-ready credentials or a fully automated deployment. Replace example hostnames, paths, and secrets; test in a staging environment before use. Never commit passwords or private keys to GitHub.

## Requirements coverage

| Requirement | Where covered |
|---|---|
| Master, slave, backup server | `docs/HA_Design.md` – Infrastructure |
| Replication setup and monitoring | `docs/HA_Design.md`, `config/`, `sql/`, `scripts/check_replication.sh` |
| Failover and recovery objectives | `docs/HA_Design.md`, `docs/Failover_Runbook.md` |
| Backup schedule and retention | `docs/HA_Design.md`, `scripts/backup.sh`, `scripts/retention.sh` |

## Important operational note

Asynchronous replication can lose transactions that have not reached the replica at the time of failure. The stated RPO is therefore a target, not a guarantee. For strict zero-data-loss requirements, use a synchronous/quorum-based architecture and validate it against the business's availability and cost needs.
