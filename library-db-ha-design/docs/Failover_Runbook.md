# Failover and Recovery Runbook

**Use only with database administrator approval.** Record incident time, operator, commands, and decisions.

## A. Before promotion

1. Confirm the primary is genuinely unavailable (host, network, MySQL service); check monitoring and application errors.
2. Notify stakeholders and stop application writes if possible.
3. **Fence the old primary:** isolate it from the application network or power it off. This prevents two writable primaries.
4. On the replica, run `SHOW REPLICA STATUS\G`. Confirm `Replica_IO_Running` and `Replica_SQL_Running`, inspect `Seconds_Behind_Source`, and compare GTID sets. Record any known lag/data-loss risk.
5. If the old primary is reachable, recover and apply all available relay logs before promotion. Do not skip errors without investigating them.

## B. Promote the replica

After confirming the old primary is fenced and the promotion is approved:

```sql
STOP REPLICA;
SET GLOBAL super_read_only = OFF;
SET GLOBAL read_only = OFF;
```

Verify the server accepts a controlled test write. Update the database DNS/VIP or application configuration to point to the promoted server. Restart/reconnect application connection pools and validate book search, member lookup, and loan create/return workflows.

## C. Restore normal topology

1. Keep the promoted server as the only writable primary.
2. Rebuild or re-provision the former primary; do not simply reconnect it as writable.
3. Configure it as a replica of the new primary using GTID auto-positioning.
4. Confirm both replication threads run and lag returns to normal.
5. Take a fresh backup, document actual RTO/RPO, and close the incident after stakeholder confirmation.

## D. Rollback / safety

If validation fails, keep writes stopped and restore service from the most recent known-good backup or a verified database node under DBA direction. Never point the application at both servers as writable. Do not delete backups until recovery is verified.
