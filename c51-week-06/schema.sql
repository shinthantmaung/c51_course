CREATE TABLE images (
    image_id     INTEGER PRIMARY KEY,
    name         TEXT NOT NULL,
    tag          TEXT NOT NULL,
    base_image   TEXT,                 -- NULL when provenance is unknown (see image 605)
    built_from   TEXT,                 -- path to the Dockerfile in your lab repo, or NULL
    owner        TEXT NOT NULL,
    purpose      TEXT NOT NULL,
    provenance   TEXT NOT NULL         -- 'authored' | 'pulled-official' | 'pulled-unknown'
);

CREATE TABLE vuln_scans (
    scan_id        INTEGER PRIMARY KEY,
    image_id       INTEGER NOT NULL REFERENCES images(image_id),
    tool           TEXT NOT NULL,      -- 'trivy' | 'grype'
    scanned_at     TEXT NOT NULL,      -- ISO-8601 UTC
    critical_count INTEGER NOT NULL DEFAULT 0,
    high_count     INTEGER NOT NULL DEFAULT 0,
    medium_count   INTEGER NOT NULL DEFAULT 0,
    low_count      INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE vulnerabilities (
    vuln_id            INTEGER PRIMARY KEY,
    scan_id            INTEGER NOT NULL REFERENCES vuln_scans(scan_id),
    cve_id             TEXT NOT NULL,
    package            TEXT NOT NULL,
    installed_version  TEXT NOT NULL,
    fixed_version      TEXT,           -- NULL = no fix available yet
    severity           TEXT NOT NULL,  -- 'critical' | 'high' | 'medium' | 'low'
    status             TEXT NOT NULL DEFAULT 'open'  -- 'open' | 'accepted_risk' | 'remediated'
);

CREATE TABLE signatures (
    sig_id          INTEGER PRIMARY KEY,
    image_id        INTEGER NOT NULL REFERENCES images(image_id),
    key_mode        TEXT NOT NULL,     -- 'key-pair' | 'keyless-oidc'
    signed_by       TEXT NOT NULL,
    signed_at       TEXT NOT NULL,
    rekor_log_index INTEGER,           -- transparency-log entry, keyless signatures only
    verified        BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE runtime_findings (
    finding_id  INTEGER PRIMARY KEY,
    image_id    INTEGER NOT NULL REFERENCES images(image_id),
    check_name  TEXT NOT NULL,   -- 'runs_as_root' | 'writable_root_fs' | 'excess_capabilities' | 'no_seccomp_profile' | 'privileged_mode'
    status      TEXT NOT NULL,   -- 'pass' | 'fail'
    evidence    TEXT
);
