/*
CREATE TABLE data_stores (
    store_id        INTEGER PRIMARY KEY,
    store_name      TEXT    NOT NULL,
    store_type      TEXT    NOT NULL,   -- 'object_storage' | 'relational_db' | 'nosql_db' | 'queue' | 'block_volume'
    cloud           TEXT    NOT NULL,   -- 'aws' | 'gcp' | 'azure'
    data_class      TEXT    NOT NULL,   -- 'public' | 'internal' | 'confidential' | 'restricted'
    encrypted_at_rest    BOOLEAN NOT NULL,
    key_type        TEXT,               -- 'provider_managed' | 'customer_managed' | NULL if unencrypted
    key_rotation_enabled BOOLEAN,
    tls_enforced     BOOLEAN,  -- transport encryption required for all connections
    publicly_accessible BOOLEAN NOT NULL,
    owner           TEXT    NOT NULL,
    last_scanned    DATE    NOT NULL
);

CREATE TABLE secrets_scan_findings (
    finding_id      INTEGER PRIMARY KEY,
    repo_path       TEXT    NOT NULL,
    file_path       TEXT    NOT NULL,
    line_number     INTEGER NOT NULL,
    secret_type     TEXT    NOT NULL,   -- 'aws_access_key' | 'db_password' | 'api_token' | 'private_key' | 'generic_high_entropy'
    commit_sha      TEXT    NOT NULL,
    committed_on    DATE    NOT NULL,
    still_valid     BOOLEAN NOT NULL,   -- has the credential been rotated/revoked since discovery?
    status          TEXT    NOT NULL DEFAULT 'open'  -- 'open' | 'rotated' | 'false_positive'
);


INSERT INTO data_stores VALUES
(1,'crunchnotes-uploads','object_storage','aws','confidential',TRUE,'customer_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(2,'crunchnotes-uploads-backup','object_storage','aws','confidential',TRUE,'provider_managed',FALSE,TRUE,FALSE,'platform-team','2026-07-14'),
(3,'crunchnotes-primary-db','relational_db','aws','restricted',TRUE,'customer_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(4,'crunchnotes-primary-db-replica','relational_db','aws','restricted',FALSE,NULL,NULL,TRUE,FALSE,'platform-team','2026-07-14'),
(5,'crunchnotes-thumbnails','object_storage','aws','internal',TRUE,'provider_managed',FALSE,FALSE,TRUE,'platform-team','2026-07-14'),
(6,'crunchnotes-session-cache','nosql_db','aws','internal',TRUE,'provider_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(7,'crunchnotes-audit-log-bucket','object_storage','aws','restricted',TRUE,'customer_managed',TRUE,TRUE,FALSE,'security-team','2026-07-14'),
(8,'crunchnotes-scratch-exports','object_storage','aws','public',FALSE,NULL,NULL,TRUE,TRUE,'analytics-team','2026-07-14'),
(9,'crunchnotes-reporting-warehouse','relational_db','aws','confidential',TRUE,'provider_managed',TRUE,FALSE,FALSE,'analytics-team','2026-07-14'),
(10,'crunchnotes-jobs-queue','queue','aws','internal',TRUE,'provider_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(11,'crunchnotes-terraform-state','object_storage','aws','restricted',TRUE,'customer_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(12,'crunchnotes-user-avatars','object_storage','aws','internal',TRUE,'provider_managed',FALSE,TRUE,TRUE,'platform-team','2026-07-14'),
(13,'crunchnotes-billing-db','relational_db','aws','restricted',TRUE,'customer_managed',TRUE,TRUE,FALSE,'billing-team','2026-07-14'),
(14,'crunchnotes-app-config-volume','block_volume','aws','internal',TRUE,'provider_managed',TRUE,NULL,FALSE,'platform-team','2026-07-14'),
(15,'crunchnotes-legacy-notes-archive','object_storage','aws','confidential',FALSE,NULL,NULL,TRUE,FALSE,'platform-team','2026-07-14'),
(16,'crunchnotes-metrics-timeseries','nosql_db','aws','internal',TRUE,'provider_managed',TRUE,TRUE,FALSE,'sre-team','2026-07-14'),
(17,'crunchnotes-ci-artifacts','object_storage','aws','internal',TRUE,'customer_managed',TRUE,TRUE,FALSE,'platform-team','2026-07-14'),
(18,'crunchnotes-shared-secrets-legacy','object_storage','aws','restricted',FALSE,NULL,NULL,TRUE,FALSE,'platform-team','2026-07-14');

*/

INSERT INTO secrets_scan_findings VALUES
(1,'crunchnotes-lab-repo','infra/terraform/rds.tf',14,'db_password','a1b2c3d','2026-03-02',TRUE,'open'),
(2,'crunchnotes-lab-repo','.env.example',3,'generic_high_entropy','a1b2c3d','2026-03-02',FALSE,'false_positive'),
(3,'crunchnotes-lab-repo','app/config/settings.py',22,'aws_access_key','7f8e9d0','2026-03-15',TRUE,'open'),
(4,'crunchnotes-lab-repo','app/config/settings.py',23,'generic_high_entropy','7f8e9d0','2026-03-15',TRUE,'open'),
(5,'crunchnotes-lab-repo','scripts/deploy.sh',41,'api_token','c4d5e6f','2026-04-08',TRUE,'open'),
(6,'crunchnotes-lab-repo','.ssh/id_rsa_deploy',1,'private_key','b9a8c7d','2026-04-19',TRUE,'open'),
(7,'crunchnotes-lab-repo','app/config/settings.py',22,'aws_access_key','1122334','2026-05-01',FALSE,'rotated'),
(8,'crunchnotes-lab-repo','tests/fixtures/sample_config.py',9,'db_password','5566778','2026-05-20',FALSE,'false_positive'),
(9,'crunchnotes-lab-repo','ops/legacy/notify_webhook.py',7,'api_token','99aabbc','2026-06-11',TRUE,'open');

