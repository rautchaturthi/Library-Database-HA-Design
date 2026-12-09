# High Availability (HA) Design – Small Business Library Database

**Scope:** MySQL 8.0 database supporting a small library application (books, members, loans).  
**Goal:** Keep the service recoverable after a database host or storage failure with a simple, affordable design.

## 1. Infrastructure components

- **Primary / master (read-write):** Hosts the authoritative library database. The application sends all inserts, updates, and deletes here.
- **Replica / slave (read-only):** Receives changes from the primary through MySQL asynchronous GTID replication. It is a warm standby and may serve carefully selected read-only reports.
- **Backup server:** Separate machine or cloud storage location holding encrypted, timestamped backups. It must not share the primary's disk or failure domain.
- **Application endpoint:** A stable DNS name or virtual IP points to the active primary. Access is restricted to application and administrator networks.

All servers use synchronized clocks, private networking, firewall restrictions, monitoring, and least-privilege accounts.

## 2. Replication setup and monitoring

Enable binary logging and a unique `server_id` on the primary. Enable relay logging, a different `server_id`, `read_only=ON`, and `super_read_only=ON` on the replica. Use GTID-based replication (`gtid_mode=ON`, `enforce_gtid_consistency=ON`) and a dedicated replication account protected by TLS. Take a consistent initial backup of the primary, restore it to the replica, then configure the replica with `SOURCE_AUTO_POSITION=1` (MySQL 8.0 syntax).

Monitor every minute:
- replication I/O and SQL thread state (`SHOW REPLICA STATUS\G`);
- `Seconds_Behind_Source` and retrieved/executed GTID sets;
- disk space, CPU, memory, connection count, and backup completion.

Alert if either replication thread stops, lag exceeds **30 seconds for 5 minutes**, disk usage exceeds 80%, or the latest backup is missing. The replica is not considered promotable until replication health and data consistency are checked.

## 3. Failover and recovery objectives

**Target RTO:** 60 minutes (maximum planned service restoration time).  
**Target RPO:** 5 minutes (maximum targeted data-loss window); asynchronous replication means actual loss may be higher during an abrupt failure.

**Failover outline:** (1) Confirm primary failure and notify the operator. (2) Fence the old primary to prevent split-brain writes. (3) Inspect replica health and replication lag; capture/apply remaining relay logs when possible. (4) Promote the replica by stopping replication and disabling read-only mode. (5) Move the application DNS/VIP to the promoted server, verify application reads/writes, and communicate recovery. (6) Rebuild the old primary as a replica before returning it to service. See the runbook for checks.

A failover is an operator-controlled action; do not automatically promote solely because a health check times out. Only one writable primary may exist at a time.

## 4. Backup schedule and retention

- **Daily:** Full logical backup every night during low usage; compress and encrypt before transfer.
- **Weekly:** Retain one full backup per week for 4 weeks.
- **Monthly:** Retain one full backup per month for 6 months.
- **Storage:** Keep backups on a separate backup server or object store, with restricted access and encryption at rest and in transit.
- **Verification:** Check backup exit status and file integrity after each run. Perform a test restore to an isolated MySQL instance at least monthly and record the result.

Backups protect against accidental deletion, corruption, and failures affecting both primary and replica. Replication is not a substitute for backup.

**Assumptions / limitations:** One primary and one asynchronous replica are appropriate for a small workload. This design does not provide automatic zero-downtime failover or guaranteed zero data loss. Test recovery procedures and adjust RTO/RPO, capacity, and retention to the library's actual needs.
