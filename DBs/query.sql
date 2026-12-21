-- week 1 and 3
-- The intended (target) tier for each asset. The CURRENT network does NOT enforce this —
-- that's the whole problem this week fixes.
CREATE TABLE network_assets (
    asset_id      INTEGER PRIMARY KEY,
    name          TEXT NOT NULL,
    private_ip    TEXT NOT NULL UNIQUE,
    role          TEXT NOT NULL,       -- load_balancer | nat_gateway | bastion | web_app | function | database | object_storage_endpoint
    target_tier   TEXT NOT NULL        -- 'public' | 'private' | 'isolated'
);

INSERT INTO network_assets VALUES
(1,'alb-crunch-notes','10.0.1.10','load_balancer','public'),
(2,'nat-gateway','10.0.1.20','nat_gateway','public'),
(3,'bastion-host','10.0.1.30','bastion','public'),
(4,'web-app-1','10.0.2.10','web_app','private'),
(5,'web-app-2','10.0.2.11','web_app','private'),
(6,'thumbnail-fn-eni','10.0.2.20','function','private'),
(7,'app-db-primary','10.0.3.10','database','isolated'),
(8,'app-db-replica','10.0.3.11','database','isolated'),
(9,'storage-endpoint','10.0.3.20','object_storage_endpoint','isolated');

-- One week's raw VPC flow-log capture from the CURRENT flat network: one /16, one
-- security group that allows all protocols, all ports, from 0.0.0.0/0, in both directions.
-- IPs outside network_assets are external/"internet" addresses, deliberately drawn from the
-- RFC 5737 documentation ranges (192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24) so nothing
-- here points at a real host.
CREATE TABLE vpc_flow_logs (
    flow_id     INTEGER PRIMARY KEY,
    captured_at TEXT NOT NULL,
    src_ip      TEXT NOT NULL,
    src_port    INTEGER,
    dst_ip      TEXT NOT NULL,
    dst_port    INTEGER NOT NULL,
    protocol    TEXT NOT NULL,   -- 'TCP' | 'UDP'
    bytes       INTEGER NOT NULL,
    packets     INTEGER NOT NULL,
    action      TEXT NOT NULL    -- 'ACCEPT' | 'REJECT'
);

INSERT INTO vpc_flow_logs VALUES
(1, '2026-07-13 09:01:02','198.51.100.5',51110,'10.0.1.10',443,'TCP',8200,14,'ACCEPT'),
(2, '2026-07-13 09:01:05','198.51.100.5',51111,'10.0.1.10',443,'TCP',15400,22,'ACCEPT'),
(3, '2026-07-13 09:03:40','198.51.100.9',51234,'10.0.1.10',443,'TCP',9100,15,'ACCEPT'),
(4, '2026-07-13 09:10:12','198.51.100.9',51240,'10.0.1.10',443,'TCP',12300,19,'ACCEPT'),
(5, '2026-07-13 09:01:02','10.0.1.10',52001,'10.0.2.10',8080,'TCP',7800,13,'ACCEPT'),
(6, '2026-07-13 09:01:05','10.0.1.10',52002,'10.0.2.11',8080,'TCP',14900,21,'ACCEPT'),
(7, '2026-07-13 09:03:40','10.0.1.10',52003,'10.0.2.10',8080,'TCP',8700,14,'ACCEPT'),
(8, '2026-07-13 09:10:12','10.0.1.10',52004,'10.0.2.11',8080,'TCP',11800,18,'ACCEPT'),
(9, '2026-07-13 09:01:03','10.0.2.10',41001,'10.0.3.10',5432,'TCP',3100,9,'ACCEPT'),
(10,'2026-07-13 09:01:06','10.0.2.11',41002,'10.0.3.10',5432,'TCP',5200,12,'ACCEPT'),
(11,'2026-07-13 09:03:41','10.0.2.10',41003,'10.0.3.10',5432,'TCP',2900,8,'ACCEPT'),
(12,'2026-07-13 09:10:13','10.0.2.11',41004,'10.0.3.10',5432,'TCP',3400,9,'ACCEPT'),
(13,'2026-07-13 09:15:00','10.0.2.10',41010,'10.0.3.11',5432,'TCP',4100,10,'ACCEPT'),
(14,'2026-07-13 09:02:00','10.0.2.20',44001,'10.0.3.20',443,'TCP',210000,180,'ACCEPT'),
(15,'2026-07-13 09:07:00','10.0.2.20',44002,'10.0.3.20',443,'TCP',185000,160,'ACCEPT'),
(16,'2026-07-13 09:12:00','10.0.2.20',44003,'10.0.3.20',443,'TCP',198000,170,'ACCEPT'),
(17,'2026-07-13 03:00:00','10.0.1.20',33001,'192.0.2.5',443,'TCP',42000000,31000,'ACCEPT'),
(18,'2026-07-13 09:00:00','10.0.2.10',45001,'192.0.2.9',443,'TCP',1200,4,'ACCEPT'),
(19,'2026-07-13 09:05:00','10.0.2.10',45002,'192.0.2.9',443,'TCP',1180,4,'ACCEPT'),
(20,'2026-07-13 09:10:00','10.0.2.11',45003,'192.0.2.9',443,'TCP',1250,4,'ACCEPT'),
(21,'2026-07-13 09:15:00','10.0.2.11',45004,'192.0.2.9',443,'TCP',1190,4,'ACCEPT'),
(22,'2026-07-13 14:00:00','10.0.2.10',45050,'192.0.2.9',443,'TCP',9800000,6400,'ACCEPT'),
(23,'2026-07-13 08:55:00','192.0.2.44',60001,'10.0.1.30',22,'TCP',4200,20,'ACCEPT'),
(24,'2026-07-13 08:58:00','10.0.1.30',22001,'10.0.2.10',22,'TCP',3900,18,'ACCEPT'),
(25,'2026-07-13 02:14:01','203.0.113.14',53211,'10.0.3.10',5432,'TCP',60,1,'ACCEPT'),
(26,'2026-07-13 02:14:02','203.0.113.14',53212,'10.0.3.10',5433,'TCP',60,1,'ACCEPT'),
(27,'2026-07-13 02:14:02','203.0.113.14',53213,'10.0.3.10',3306,'TCP',60,1,'ACCEPT'),
(28,'2026-07-13 02:14:03','203.0.113.14',53214,'10.0.3.10',27017,'TCP',60,1,'ACCEPT'),
(29,'2026-07-13 02:14:05','203.0.113.14',53220,'10.0.3.11',5432,'TCP',60,1,'ACCEPT'),
(30,'2026-07-13 02:20:11','203.0.113.14',53300,'10.0.2.10',22,'TCP',540,6,'ACCEPT'),
(31,'2026-07-13 02:25:40','198.51.100.5',59012,'10.0.1.30',22,'TCP',480,5,'ACCEPT'),
(32,'2026-07-13 03:31:00','10.0.3.10',51900,'203.0.113.77',53,'UDP',54210,40,'ACCEPT'),
(33,'2026-07-13 03:36:00','10.0.3.10',51901,'203.0.113.77',53,'UDP',55890,41,'ACCEPT'),
(34,'2026-07-13 03:41:00','10.0.3.10',51902,'203.0.113.77',53,'UDP',53120,39,'ACCEPT'),
(35,'2026-07-13 03:46:00','10.0.3.10',51903,'203.0.113.77',53,'UDP',56010,41,'ACCEPT'),
(36,'2026-07-13 03:51:00','10.0.3.10',51904,'203.0.113.77',53,'UDP',54700,40,'ACCEPT'),
(37,'2026-07-13 03:56:00','10.0.3.10',51905,'203.0.113.77',53,'UDP',55330,40,'ACCEPT'),
(38,'2026-07-13 04:10:00','10.0.2.11',52233,'203.0.113.77',4444,'TCP',128000,90,'ACCEPT'),
(39,'2026-07-13 02:14:06','203.0.113.14',53225,'10.0.3.10',22,'TCP',0,1,'REJECT'),
(40,'2026-07-13 05:00:00','10.0.2.10',60000,'203.0.113.99',6667,'TCP',0,1,'REJECT');

-- Destinations Crunch Notes is actually allowed to send traffic to. You'll query flows
-- that are NOT on this list in Lecture 2 and Challenge 2.
CREATE TABLE approved_egress_destinations (
    dest_id   INTEGER PRIMARY KEY,
    dest_ip   TEXT NOT NULL,
    dest_port INTEGER NOT NULL,
    protocol  TEXT NOT NULL,
    purpose   TEXT NOT NULL
);

INSERT INTO approved_egress_destinations VALUES
(1,'192.0.2.5',443,'TCP','OS package mirror (patching)'),
(2,'192.0.2.9',443,'TCP','Telemetry/observability vendor');

-- Your designed reachability policy. Empty until Exercise 1/2 — you fill this in yourself.
CREATE TABLE expected_reachability (
    rule_id   INTEGER PRIMARY KEY,
    src_tier  TEXT NOT NULL,   -- 'internet' | 'public' | 'private' | 'isolated'
    dst_tier  TEXT NOT NULL,
    dst_port  INTEGER NOT NULL,
    protocol  TEXT NOT NULL,
    purpose   TEXT NOT NULL
);

-- A view you'll use constantly: every flow, tagged with the tier each end belongs to.
-- Anything not in network_assets is treated as 'internet'.
CREATE VIEW flow_with_tiers AS
SELECT f.*,
       COALESCE(sa.target_tier, 'internet') AS src_tier,
       COALESCE(da.target_tier, 'internet') AS dst_tier,
       sa.name AS src_name,
       da.name AS dst_name
FROM vpc_flow_logs f
LEFT JOIN network_assets sa ON sa.private_ip = f.src_ip
LEFT JOIN network_assets da ON da.private_ip = f.dst_ip;
