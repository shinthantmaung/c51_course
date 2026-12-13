### **Detection Queries for suspicious IAM calls**

1. 
```sql
SELECT p.event_id        AS passrole_event_id,
       p.event_time      AS passrole_time,
       p.principal_arn,
       p.resource_arn    AS passed_role_arn,
       c.event_id        AS compute_event_id,
       c.event_time      AS compute_time,
       c.event_source    AS compute_service,
       c.event_name      AS compute_action,
       c.resource_arn    AS created_resource
FROM iam_access_log p
JOIN iam_access_log c
  ON  c.principal_arn = p.principal_arn
  AND c.event_source  IN ('lambda.amazonaws.com',
                          'ec2.amazonaws.com',
                          'ecs.amazonaws.com')
  AND c.event_name    IN ('CreateFunction','RunInstances','RunTask')
  AND c.error_code IS NULL
  AND datetime(c.event_time) >  datetime(p.event_time)
  AND datetime(c.event_time) <= datetime(p.event_time, '+10 minutes')   -- Postgres: p.event_time::timestamptz + interval '10 min'
WHERE p.event_source = 'iam.amazonaws.com'
  AND p.event_name   = 'PassRole'
  AND p.error_code IS NULL
  AND p.resource_arn <> p.principal_arn;   
```
**Why**: passRole followed immediately by compute creation is a dangerous activity. <br>
**Note**: In reality, "passRole" does not exist as separate API call. It acts like a permission check when assigning a role for createCompute. 

---

2. 
```sql
-- 2a. Any successful policy-version rewrite
SELECT event_id, event_time, principal_arn, event_name,
       resource_arn AS policy_arn, source_ip, mfa_authenticated
FROM iam_access_log
WHERE event_source = 'iam.amazonaws.com'
  AND event_name IN ('CreatePolicyVersion','SetDefaultPolicyVersion')
  AND error_code IS NULL;

-- 2b. CreatePolicyVersion immediately followed by SetDefaultPolicyVersion on the same policy
SELECT cp.event_id        AS create_pv_event,
       sp.event_id        AS set_default_event,
       cp.event_time      AS create_pv_time,
       sp.event_time      AS set_default_time,
       cp.principal_arn,
       cp.resource_arn    AS policy_arn,
       cp.source_ip
FROM iam_access_log cp
JOIN iam_access_log sp
  ON  sp.resource_arn = cp.resource_arn
  AND sp.event_name   = 'SetDefaultPolicyVersion'
  AND sp.event_source = 'iam.amazonaws.com'
  AND sp.error_code IS NULL
  AND datetime(sp.event_time) >  datetime(cp.event_time)
  AND datetime(sp.event_time) <= datetime(cp.event_time, '+1 hour')
WHERE cp.event_name   = 'CreatePolicyVersion'
  AND cp.event_source = 'iam.amazonaws.com'
  AND cp.error_code IS NULL;
```

**Why**: CreatePolicyVersion immediately followed by SetPolicyVersion is dangerous. CreatePolicyVersion for multi-principal policy is also extremely dangerous.<br>
**Note**: It is not possible to know which policy is multi-principal with current table data. 

---

3. 
```sql
SELECT event_id, event_time, principal_arn, event_name,
       resource_arn AS target_identity, source_ip, mfa_authenticated
FROM iam_access_log
WHERE event_source = 'iam.amazonaws.com'
  AND event_name IN ('AttachUserPolicy','AttachRolePolicy')
  AND error_code IS NULL
  AND (resource_arn IS NULL OR resource_arn <> principal_arn); 
```

**Why**: Attaching Policy other user or role is dangerous. If the policy getting attached is high-priv, it can escalate the harm. <br>
**Note**: It is not possible to know which policy is the one getting attached with current table data. 

---

4. 
```sql
-- 4a. Successful AssumeRole without MFA (high signal when the role normally requires MFA)
SELECT event_id, event_time, principal_arn,
       resource_arn AS assumed_role, source_ip, mfa_authenticated
FROM iam_access_log
WHERE event_source = 'sts.amazonaws.com'
  AND event_name   = 'AssumeRole'
  AND error_code IS NULL
  AND mfa_authenticated = FALSE;

-- 4b. (optional) AssumeRole into a role whose name marks it as privileged
SELECT event_id, event_time, principal_arn, resource_arn AS assumed_role, source_ip
FROM iam_access_log
WHERE event_source = 'sts.amazonaws.com'
  AND event_name   = 'AssumeRole'
  AND error_code IS NULL
  AND (resource_arn LIKE '%admin%' OR resource_arn LIKE '%root%' OR resource_arn LIKE '%power%');
```

**Why**: Getting assumed by principal not on role's allow-list is dangerous. Also assuming high-priv roles without MFA is a bad one<br>
**Note**: It is not possible to know allow-list or high-priv roles with current table data. 
 
---

5. 
```sql
SELECT event_id, event_time, principal_arn,
       resource_arn AS target_user, source_ip, mfa_authenticated
FROM iam_access_log
WHERE event_source = 'iam.amazonaws.com'
  AND event_name   = 'CreateAccessKey'
  AND error_code IS NULL
  AND resource_arn IS NOT NULL
  AND resource_arn <> principal_arn;   -- key created for someone else
```

**Why**: Creating static access key for someone else is suspicious and dangerous activity
