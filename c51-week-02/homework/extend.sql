INSERT INTO iam_access_log VALUES
(41,'2026-06-08T02:00:11Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','iam.amazonaws.com','GetAccountAuthorizationDetails',NULL,'198.51.100.7','us-east-1',FALSE,NULL),
(42,'2026-06-08T02:01:40Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','iam.amazonaws.com','ListRoles',NULL,'198.51.100.7','us-east-1',FALSE,NULL),
(43,'2026-06-08T02:03:02Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','config.amazonaws.com','DescribeConfigurationRecorders',NULL,'198.51.100.7','us-east-1',FALSE,NULL),
(44,'2026-06-08T02:04:15Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','access-analyzer.amazonaws.com','ListFindings','arn:aws:access-analyzer:us-east-1:100200300400:analyzer/org-analyzer','198.51.100.7','us-east-1',FALSE,NULL),
(45,'2026-06-15T02:00:09Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','iam.amazonaws.com','ListUsers',NULL,'198.51.100.7','us-east-1',FALSE,NULL),
(46,'2026-06-15T02:01:22Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','iam.amazonaws.com','GetServiceLastAccessedDetails','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','198.51.100.7','us-east-1',FALSE,NULL),
(47,'2026-06-15T02:03:55Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','config.amazonaws.com','GetComplianceSummaryByResourceType',NULL,'198.51.100.7','us-east-1',FALSE,NULL),
(48,'2026-06-15T02:05:08Z','arn:aws:iam::100200300400:role/cloudgoat-scanner-role','AssumedRole','access-analyzer.amazonaws.com','ListAnalyzers',NULL,'198.51.100.7','us-east-1',FALSE,NULL);

SELECT event_id, event_time, event_source, event_name
FROM iam_access_log
WHERE principal_arn = 'arn:aws:iam::100200300400:role/cloudgoat-scanner-role'
  AND event_name NOT LIKE 'Get%'
  AND event_name NOT LIKE 'List%'
  AND event_name NOT LIKE 'Describe%'
  AND event_name NOT LIKE 'Select%'
  AND event_name NOT LIKE 'Validate%';
-- Does the role run any write actions? Expected: 0 rows

SELECT substr(event_time,1,10) AS scan_date,
       COUNT(*)               AS events,
       MIN(event_time)        AS first_event,
       MAX(event_time)        AS last_event
FROM iam_access_log
WHERE principal_arn = 'arn:aws:iam::100200300400:role/cloudgoat-scanner-role'
GROUP BY 1
ORDER BY 1;
-- Does the role run 4 events per week across 2 weeks? Expected: 2026-06-08 (4 events), 2026-06-15 (4 events)

SELECT substr(event_time,1,10) AS scan_date,
       COUNT(DISTINCT event_source) AS services_covered
FROM iam_access_log
WHERE principal_arn = 'arn:aws:iam::100200300400:role/cloudgoat-scanner-role'
GROUP BY 1
HAVING COUNT(DISTINCT event_source) < 3;
-- Does the role run actually 3 required services? Expected: 0 rows
