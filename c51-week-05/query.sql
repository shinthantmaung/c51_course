/*
-- These three exist from Week 1; IF NOT EXISTS makes this block safe to re-run.
CREATE TABLE IF NOT EXISTS assets (
    asset_id      INTEGER PRIMARY KEY,
    name          TEXT NOT NULL,
    asset_type    TEXT NOT NULL,      -- 'storage' | 'compute' | 'database' | 'identity' | 'network' | 'logging'
    cloud         TEXT NOT NULL,      -- 'aws' | 'gcp' | 'azure' | 'saas'
    owner         TEXT NOT NULL,
    data_class    TEXT NOT NULL,      -- 'public' | 'internal' | 'confidential' | 'restricted'
    notes         TEXT
);

CREATE TABLE IF NOT EXISTS findings (
    finding_id     INTEGER PRIMARY KEY,
    asset_id       INTEGER NOT NULL REFERENCES assets(asset_id),
    found_on       DATE NOT NULL,
    severity       TEXT NOT NULL,     -- 'low' | 'medium' | 'high' | 'critical'
    title          TEXT NOT NULL,
    evidence       TEXT,
    status         TEXT NOT NULL DEFAULT 'open'   -- 'open' | 'accepted_risk' | 'remediated'
);

-- New this week: the scanner runs and the benchmark controls findings map to.
CREATE TABLE IF NOT EXISTS scans (
    scan_id     INTEGER PRIMARY KEY,
    tool        TEXT NOT NULL,        -- 'prowler' | 'scoutsuite' | 'steampipe'
    account_id  TEXT NOT NULL,
    run_label   TEXT NOT NULL,        -- 'baseline' | 'rescan-2wk' | ...
    run_at      TEXT NOT NULL         -- ISO-8601 UTC
);

CREATE TABLE IF NOT EXISTS cis_controls (
    control_id       TEXT PRIMARY KEY,  -- e.g. '2.1.5'
    benchmark        TEXT NOT NULL,     -- 'CIS AWS Foundations Benchmark v3.0'
    section          TEXT NOT NULL,     -- '1 Identity and Access Management', etc.
    title            TEXT NOT NULL,
    default_severity TEXT NOT NULL      -- the benchmark's own severity, before your triage
);

-- Extend findings with the columns a real CSPM ingestion needs.
-- SQLite: run each ALTER separately; it errors harmlessly if the column already exists on a re-run — drop the CREATE/ALTER pair for columns you've already added.
ALTER TABLE findings ADD COLUMN scan_id       INTEGER REFERENCES scans(scan_id);
ALTER TABLE findings ADD COLUMN check_id      TEXT;    -- the tool's own check name, e.g. 's3_bucket_public_access'
ALTER TABLE findings ADD COLUMN cis_control   TEXT    REFERENCES cis_controls(control_id);
ALTER TABLE findings ADD COLUMN raw_severity  TEXT;    -- what the tool said, before you triage
ALTER TABLE findings ADD COLUMN resource_id   TEXT;    -- the specific ARN/resource the check ran against
ALTER TABLE findings ADD COLUMN blast_radius  TEXT;    -- 'resource' | 'account' | 'network'
ALTER TABLE findings ADD COLUMN exploitability TEXT;   -- 'internal-only' | 'requires-auth' | 'internet-reachable'
ALTER TABLE findings ADD COLUMN risk_score    INTEGER; -- computed in Lecture 3 / Exercise 3
*/

/*
INSERT INTO assets (asset_id, name, asset_type, cloud, owner, data_class, notes) VALUES
(101,'crunchlabs-reports','storage','aws','data-team','confidential','S3 bucket serving Q-report CSVs to the dana-analytics role'),
(102,'crunchlabs-raw','storage','aws','data-eng','restricted','S3 landing bucket for legacy-svc-etl raw uploads'),
(103,'crunchlabs-backups','storage','aws','platform','restricted','S3 bucket holding nightly RDS snapshots'),
(104,'crunchlabs-api-db','database','aws','platform','confidential','RDS Postgres backing the Crunch Notes API'),
(105,'crunchlabs-api','compute','aws','platform','internal','Lambda function serving the Crunch Notes API'),
(106,'crunchlabs-web-sg','network','aws','platform','internal','Security group attached to the public web tier'),
(107,'crunchlabs-jump-host','compute','aws','platform','internal','EC2 bastion used for break-glass admin access'),
(108,'crunchlabs-trail','logging','aws','security','internal','Organization CloudTrail'),
(109,'crunchlabs-kms-data-key','identity','aws','security','restricted','Customer-managed KMS key encrypting restricted data'),
(110,'root-account','identity','aws','security','restricted','The AWS account root user');
*/

INSERT INTO cis_controls (control_id, benchmark, section, title, default_severity) VALUES
('1.4','CIS AWS Foundations Benchmark v3.0','1 Identity and Access Management','Ensure no ''root'' user account access key exists','critical'),
('1.5','CIS AWS Foundations Benchmark v3.0','1 Identity and Access Management','Ensure MFA is enabled for the ''root'' user account','critical'),
('1.12','CIS AWS Foundations Benchmark v3.0','1 Identity and Access Management','Ensure credentials unused for 45 days or more are disabled','medium'),
('2.1.1','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure S3 bucket policy denies HTTP (non-TLS) requests','medium'),
('2.1.2','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure S3 buckets employ default server-side encryption','high'),
('2.1.5','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure S3 Block Public Access is enabled at the bucket level','critical'),
('2.1.6','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure S3 bucket versioning is enabled','low'),
('2.3.1','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure RDS instances have encryption at rest enabled','high'),
('2.3.3','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure RDS instances are not publicly accessible','critical'),
('2.6.1','CIS AWS Foundations Benchmark v3.0','2 Storage','Ensure key rotation is enabled for customer-managed KMS keys','medium'),
('3.1','CIS AWS Foundations Benchmark v3.0','3 Logging','Ensure CloudTrail is enabled in all regions','high'),
('3.2','CIS AWS Foundations Benchmark v3.0','3 Logging','Ensure CloudTrail log file validation is enabled','medium'),
('3.5','CIS AWS Foundations Benchmark v3.0','3 Logging','Ensure CloudTrail trails are encrypted with KMS','medium'),
('4.3','CIS AWS Foundations Benchmark v3.0','4 Monitoring','Ensure a log metric filter and alarm exist for unauthorized API calls','low'),
('5.2','CIS AWS Foundations Benchmark v3.0','5 Networking','Ensure no security group allows ingress from 0.0.0.0/0 to port 22','high'),
('5.3','CIS AWS Foundations Benchmark v3.0','5 Networking','Ensure no security group allows ingress from 0.0.0.0/0 to port 3389','high');

