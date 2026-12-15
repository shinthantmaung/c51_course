-- 1. All events where the call failed
SELECT *
FROM iam_access_log
WHERE error_code IS NOT NULL
ORDER BY event_time;

-- 2. Distinct principal_arn values in the whole table
SELECT DISTINCT principal_arn
FROM iam_access_log
ORDER BY principal_arn;

-- 3. All events from principal_type = 'AssumedRole'
SELECT *
FROM iam_access_log
WHERE principal_type = 'AssumedRole'
ORDER BY event_time;

-- 4. Count of events per principal_arn, descending
SELECT principal_arn, COUNT(*) AS event_count
FROM iam_access_log
GROUP BY principal_arn
ORDER BY event_count DESC;

-- 5. mfa_authenticated = FALSE from an IAMUser (not AssumedRole)
SELECT *
FROM iam_access_log
WHERE mfa_authenticated = FALSE
  AND principal_type = 'IAMUser'
ORDER BY event_time;

-- 6. Every distinct event_source touched this week
SELECT DISTINCT event_source
FROM iam_access_log
ORDER BY event_source;

-- 7. All iam.amazonaws.com events, ordered by time
SELECT *
FROM iam_access_log
WHERE event_source = 'iam.amazonaws.com'
ORDER BY event_time;

-- 8. Events where resource_arn names a DIFFERENT principal than principal_arn
--    Heuristic: resource_arn is an IAM user/role ARN (or sts assumed-role)
--    and does not match the caller's own ARN / short name.
SELECT *
FROM iam_access_log
WHERE resource_arn IS NOT NULL
  AND resource_arn <> principal_arn
  AND (
        resource_arn LIKE 'arn:aws:iam::%:user/%'
     OR resource_arn LIKE 'arn:aws:iam::%:role/%'
     OR resource_arn LIKE 'arn:aws:sts::%:assumed-role/%'
      )
  -- drop cases where the resource names the same short name as the caller
  AND lower(substr(resource_arn, instr(resource_arn, '/') + 1))
      <> lower(substr(principal_arn, instr(principal_arn, '/') + 1))
ORDER BY event_time;

-- 9. Earliest and latest event_time in the table
SELECT MIN(event_time) AS earliest_event,
       MAX(event_time) AS latest_event
FROM iam_access_log;

-- 10. Count of events per source_ip
SELECT source_ip, COUNT(*) AS event_count
FROM iam_access_log
GROUP BY source_ip
ORDER BY event_count DESC;

-- 11. Events from the two marco-intern IPs
SELECT *
FROM iam_access_log
WHERE source_ip IN ('192.0.2.77', '192.0.2.201')
ORDER BY event_time;

-- 12. Every AssumeRole event and who assumed what
--     principal_arn = the caller; resource_arn = the role being assumed.
SELECT event_time,
       principal_arn        AS caller,
       resource_arn         AS role_assumed,
       source_ip,
       aws_region,
       error_code
FROM iam_access_log
WHERE event_name LIKE 'AssumeRole%'
ORDER BY event_time;

-- 13. All events in ap-southeast-1
SELECT *
FROM iam_access_log
WHERE aws_region = 'ap-southeast-1'
ORDER BY event_time;

-- 14. Count of distinct aws_region values touched by each principal_arn
SELECT principal_arn,
       COUNT(DISTINCT aws_region) AS distinct_regions
FROM iam_access_log
GROUP BY principal_arn
ORDER BY distinct_regions DESC;

-- 15. Every S3 data-plane event (PutObject / GetObject / ListBucket)
SELECT *
FROM iam_access_log
WHERE event_source = 's3.amazonaws.com'
  AND event_name IN ('PutObject', 'GetObject', 'ListBucket')
ORDER BY event_time;

-- 16. Every event where error_code = 'AccessDenied' specifically
SELECT *
FROM iam_access_log
WHERE error_code = 'AccessDenied'
ORDER BY event_time;

-- 17. All events between '2026-06-02' and '2026-06-05' inclusive
SELECT *
FROM iam_access_log
WHERE event_time >= '2026-06-02T00:00:00Z'
  AND event_time <  '2026-06-06T00:00:00Z'   -- exclusive upper bound => whole day 06-05 included
ORDER BY event_time;

-- 18. Every distinct (principal_arn, event_source) pair
SELECT DISTINCT principal_arn, event_source
FROM iam_access_log
ORDER BY principal_arn, event_source;

-- 19. The four highest-severity primitives
SELECT *
FROM iam_access_log
WHERE event_name IN (
        'CreateAccessKey',
        'AttachUserPolicy',
        'CreatePolicyVersion',
        'SetDefaultPolicyVersion'
      )
ORDER BY event_time;

-- 20a. Per principal: earliest and latest event_time (activity window)
SELECT principal_arn,
       MIN(event_time) AS first_seen,
       MAX(event_time) AS last_seen
FROM iam_access_log
GROUP BY principal_arn
ORDER BY principal_arn;

-- 20b. If you want the FULL ROWS of each principal's first and last event:
WITH ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY principal_arn ORDER BY event_time ASC)  AS rn_first,
           ROW_NUMBER() OVER (PARTITION BY principal_arn ORDER BY event_time DESC) AS rn_last
    FROM iam_access_log
)
SELECT *
FROM ranked
WHERE rn_first = 1 OR rn_last = 1
ORDER BY principal_arn, event_time;
