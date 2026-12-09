-- Run on PRIMARY as an administrator. Replace the example password.
CREATE USER 'replicator'@'REPLICA_PRIVATE_IP'
  IDENTIFIED BY 'REPLACE_WITH_A_LONG_RANDOM_SECRET'
  REQUIRE SSL;

GRANT REPLICATION SLAVE ON *.* TO 'replicator'@'REPLICA_PRIVATE_IP';

-- On the REPLICA, after restoring a consistent primary backup:
-- Replace host, username, password, and certificate settings as appropriate.
-- MySQL 8.0.23+ uses SOURCE terminology:
-- CHANGE REPLICATION SOURCE TO
--   SOURCE_HOST='PRIMARY_PRIVATE_IP',
--   SOURCE_USER='replicator',
--   SOURCE_PASSWORD='REPLACE_WITH_SECRET',
--   SOURCE_SSL=1,
--   SOURCE_AUTO_POSITION=1;
-- START REPLICA;
-- SHOW REPLICA STATUS\\G

-- Monitoring query on the replica:
-- SHOW REPLICA STATUS\\G
