SELECT * FROM data_stores WHERE encrypted_at_rest = FALSE; -- Anything unencrypted
-- 4 rows

SELECT * FROM data_stores WHERE encrypted_at_rest = FALSE AND publicly_accessible = TRUE; -- Public AND unencrypted(Gap 1 + Gap 4)
-- 1 row

SELECT * FROM data_stores WHERE data_class IN ('confidential', 'restricted') AND key_type = 'provider_managed'; -- Provider-managed keys on sensitive data(Gap 2)
-- 2 rows

SELECT * FROM data_stores WHERE tls_enforced = FALSE; -- TLS not enforced
-- 2 rows

SELECT * FROM data_stores WHERE data_class IN ('confidential', 'restricted') AND publicly_accessible=TRUE; -- Public access on anything above internal
-- 0 row

SELECT * FROM data_stores WHERE key_type = 'customer_managed' AND key_rotation_enabled = FALSE; -- Rotation not enabled, encrypted with a customer-managed key anyway
-- 0 row

SELECT * FROM data_stores WHERE encrypted_at_rest = 1 AND key_type = 'customer_managed' AND tls_enforced = 1 AND (publicly_accessible = 0 OR data_class = 'internal'); -- A single "clean" query implementing all four gates
-- 6 rows

SELECT * FROM (
    SELECT
        store_id,
        store_name,
        store_type,
        cloud,
        data_class,
        encrypted_at_rest,
        key_type,
        key_rotation_enabled,
        tls_enforced,
        publicly_accessible,
        owner,
        last_scanned,
        CASE
            WHEN publicly_accessible = 1
                 AND data_class IN ('confidential', 'restricted') THEN 'critical'
            WHEN encrypted_at_rest = 0                            THEN 'high'
            WHEN key_type = 'provider_managed'
                 AND data_class IN ('confidential', 'restricted') THEN 'medium'
            ELSE 'low'
        END AS severity
    FROM data_stores
    WHERE NOT (
        encrypted_at_rest = 1
        AND key_type = 'customer_managed'
        AND tls_enforced = 1
        AND (publicly_accessible = 0 OR data_class = 'internal')
    )
)
ORDER BY
    CASE severity
        WHEN 'critical' THEN 1
        WHEN 'high'     THEN 2
        WHEN 'medium'   THEN 3
        WHEN 'low'      THEN 4
    END,
    store_id; -- Severity-ranked findings list — 'critical' if publicly_accessible = TRUE and data_class IN ('confidential','restricted'); 'high' if encrypted_at_rest = FALSE; 'medium' if key_type = 'provider_managed' on a sensitive class; 'low' otherwise
-- 12 rows

SELECT
    owner,
    COUNT(*) AS finding_count
FROM data_stores
WHERE NOT (
    encrypted_at_rest = 1
    AND key_type = 'customer_managed'
    AND tls_enforced = 1
    AND (publicly_accessible = 0 OR data_class = 'internal')
)
GROUP BY owner
ORDER BY finding_count DESC, owner; -- Which team has the most work to do?
-- 3 rows


