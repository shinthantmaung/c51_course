INSERT INTO images (image_id, name, tag, base_image, built_from, owner, purpose, provenance) VALUES
(601,'crunchnotes-api-bloated','latest','python:3.11-bullseye','docker/api/Dockerfile.bloated','platform','Crunch Notes public API — the pre-hardening baseline this week measures against','authored'),
(602,'crunchnotes-worker','v1.4.0','node:18-bullseye','docker/worker/Dockerfile','platform','Background worker draining the message queue (from Week 1''s architecture) and sending email notifications','authored'),
(603,'crunchnotes-thumbnail-fn','v0.9.2','python:3.11-slim','docker/thumbnail/Dockerfile','data-eng','Thumbnail-resize function triggered by uploads to the storage bucket','authored'),
(604,'legacy-etl-image','latest','ubuntu:18.04',NULL,'data-eng','Old nightly ETL box nobody has touched in over two years — still running, still root, still has sudo and an SSH client installed','authored'),
(605,'unknown-vendor-image','v2.1',NULL,NULL,'unknown','Third-party image referenced in a vendor''s install script, pulled once for evaluation, never verified or scanned','pulled-unknown');

INSERT INTO vuln_scans (scan_id, image_id, tool, scanned_at, critical_count, high_count, medium_count, low_count) VALUES
(6001,601,'trivy','2026-07-13T09:00:00Z',3,1,3,2),
(6002,604,'trivy','2026-07-13T09:05:00Z',3,2,1,2),
(6003,603,'trivy','2026-07-13T09:10:00Z',0,1,1,1),
(6004,602,'trivy','2026-07-13T09:15:00Z',2,1,2,1);

INSERT INTO vulnerabilities (vuln_id, scan_id, cve_id, package, installed_version, fixed_version, severity) VALUES
-- crunchnotes-api-bloated (scan 6001) — 9 findings
(1,6001,'CVE-2022-37434','zlib1g','1:1.2.11.dfsg-2+deb11u1','1:1.2.11.dfsg-2+deb11u2','critical'),
(2,6001,'CVE-2021-3711','openssl','1.1.1n-0+deb11u3','1.1.1n-0+deb11u4','critical'),
(3,6001,'CVE-2021-4034','policykit-1','0.105-31','0.105-31+deb11u1','critical'),
(4,6001,'CVE-2022-40897','python3-setuptools','58.1.0','65.5.1','high'),
(5,6001,'CVE-2022-3219','gnupg2','2.2.27-2','2.2.27-3','medium'),
(6,6001,'CVE-2021-33574','libc6','2.31-13','2.31-13+deb11u5','medium'),
(7,6001,'CVE-2022-27943','libstdc++6','10.2.1-6','10.2.1-6+deb11u1','medium'),
(8,6001,'CVE-2023-29383','passwd','1:4.8.1-1','1:4.8.1-2','low'),
(9,6001,'CVE-2016-2781','coreutils','8.32-4',NULL,'low'),
-- legacy-etl-image (scan 6002) — 8 findings
(10,6002,'CVE-2021-3156','sudo','1.8.21p2-3ubuntu1','1.8.21p2-3ubuntu1.4','critical'),
(11,6002,'CVE-2021-4034','policykit-1','0.105-20',NULL,'critical'),
(12,6002,'CVE-2022-37434','zlib1g','1:1.2.11.dfsg-0ubuntu2','1:1.2.11.dfsg-0ubuntu2.2','critical'),
(13,6002,'CVE-2020-15778','openssh-client','1:7.6p1-4',NULL,'high'),
(14,6002,'CVE-2021-3711','openssl','1.1.1-1ubuntu2.1','1.1.1-1ubuntu2.1~18.04.20','high'),
(15,6002,'CVE-2019-3462','apt','1.6.12','1.6.14','medium'),
(16,6002,'CVE-2016-2781','coreutils','8.28-1ubuntu1',NULL,'low'),
(17,6002,'CVE-2017-18018','coreutils','8.28-1ubuntu1',NULL,'low'),
-- crunchnotes-thumbnail-fn (scan 6003) — 3 findings, already fairly clean
(18,6003,'CVE-2022-40897','python3-setuptools','58.1.0','65.5.1','high'),
(19,6003,'CVE-2021-33574','libc6','2.31-13','2.31-13+deb11u5','medium'),
(20,6003,'CVE-2023-29383','passwd','1:4.8.1-1','1:4.8.1-2','low'),
-- crunchnotes-worker (scan 6004) — 6 findings
(21,6004,'CVE-2022-37434','zlib1g','1:1.2.11.dfsg-2+deb11u1','1:1.2.11.dfsg-2+deb11u2','critical'),
(22,6004,'CVE-2021-3711','openssl','1.1.1n-0+deb11u3','1.1.1n-0+deb11u4','critical'),
(23,6004,'CVE-2022-25883','semver','6.3.0','7.5.2','high'),
(24,6004,'CVE-2022-3517','minimatch','3.0.4','3.0.5','medium'),
(25,6004,'CVE-2021-33574','libc6','2.31-13','2.31-13+deb11u5','medium'),
(26,6004,'CVE-2023-29383','passwd','1:4.8.1-1','1:4.8.1-2','low');

INSERT INTO runtime_findings (finding_id, image_id, check_name, status, evidence) VALUES
(1,601,'runs_as_root','fail','Dockerfile never declares USER; process list shows uid 0'),
(2,601,'writable_root_fs','fail','no --read-only on docker-compose service; app writes temp files straight into /app'),
(3,601,'excess_capabilities','fail','no cap-drop applied; container retains the full default capability set'),
(4,601,'no_seccomp_profile','fail','container started with --security-opt seccomp=unconfined, leftover from a debugging session'),
(5,601,'privileged_mode','fail','docker-compose.yml sets privileged: true, leftover from an old hardware-debug prototype, never removed'),
(6,604,'runs_as_root','fail','no USER instruction; base ubuntu:18.04 image, all processes run as root'),
(7,604,'writable_root_fs','fail','ETL job writes scratch files directly under /tmp on the root filesystem'),
(8,604,'excess_capabilities','fail','SYS_ADMIN capability retained for a legacy bind-mount step nobody has revisited'),
(9,604,'no_seccomp_profile','fail','run with --security-opt seccomp=unconfined to work around an old glibc syscall issue, never revisited'),
(10,604,'privileged_mode','pass','not started with --privileged, at least'),
(11,602,'runs_as_root','fail','Dockerfile never adds a USER instruction'),
(12,602,'writable_root_fs','pass','compose already sets read_only: true; job output goes to a mounted volume'),
(13,602,'excess_capabilities','fail','NET_ADMIN capability still granted from a requirement that no longer applies'),
(14,602,'no_seccomp_profile','pass','default Docker seccomp profile in effect, not overridden'),
(15,602,'privileged_mode','pass','not started with --privileged'),
(16,603,'runs_as_root','fail','Dockerfile never adds a USER instruction despite the slim base image'),
(17,603,'writable_root_fs','pass','function platform mounts the filesystem read-only by default'),
(18,603,'excess_capabilities','pass','platform applies cap-drop ALL by default for function workloads'),
(19,603,'no_seccomp_profile','pass','default seccomp profile in effect'),
(20,603,'privileged_mode','pass','not started with --privileged');
