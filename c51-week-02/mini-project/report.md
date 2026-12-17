## **Before And After Policy Hardening**

| Path | before | after |
|---|---|---|
| `iam:AttachUserPolicy` on self | allowed | implicitDeny |
| `iam:CreateAccessKey` on another user | allowed | implicitDeny |
| `iam:PassRole` on `LabAdminRole` | allowed | implicitDeny |
| `lambda:CreateFunction` | allowed | implicitDeny |
| `lambda:UpdateFunctionCode` on `checkout-api-handler` (legitimate job) | — | allowed |

**WHY**: This is a deploy identity for `checkout-api-handler` function. So We only gave it what it needed and revoked everything else. 

---

## **SQL table**

```sql
DROP TABLE IF EXISTS policy_permissions;

CREATE TABLE policy_permissions (
    id                    INTEGER PRIMARY KEY,
    policy_label          TEXT    NOT NULL,   -- 'before' or 'after'
    action                TEXT    NOT NULL,   -- e.g. 'iam:AttachUserPolicy'
    resource              TEXT    NOT NULL,   -- the Resource ARN/pattern granted
    is_wildcard_resource  BOOLEAN NOT NULL,
    is_privesc_primitive BOOLEAN NOT NULL    -- true if this action is one of Lecture 2's six
);

INSERT INTO policy_permissions
    (id, policy_label, action, resource, is_wildcard_resource, is_privesc_primitive)
VALUES
    -- ── BEFORE: vulnerable-policy.json ────────────────────────────────
    (1, 'before', 'iam:AttachUserPolicy',  '*', TRUE,  TRUE),
    (2, 'before', 'iam:CreateAccessKey',   '*', TRUE,  TRUE),
    (3, 'before', 'iam:PassRole',          '*', TRUE,  TRUE),
    (4, 'before', 'lambda:CreateFunction', '*', TRUE,  FALSE),
    -- ── AFTER:  hardened-policy.json ──────────────────────────────────
    (5, 'after', 'lambda:UpdateFunctionCode',
        'arn:aws:lambda:us-east-1:119590993706:function:checkout-api-handler', FALSE, FALSE),
    (6, 'after', 'lambda:GetFunction',
        'arn:aws:lambda:us-east-1:119590993706:function:checkout-api-handler', FALSE, FALSE),
    (7, 'after', 'lambda:GetFunctionConfiguration',
        'arn:aws:lambda:us-east-1:119590993706:function:checkout-api-handler', FALSE, FALSE);
```

**Note**: We flagged CreateFunction as non-privesc-primitive since it alone can't cause privesc unless paired with passRole. 

---

## **Queries**
#### 1. Total permission count, before vs. after
```sql
SELECT   policy_label,
         COUNT(*) AS permission_count
FROM     policy_permissions
GROUP BY policy_label
ORDER BY policy_label;
```
╭──────────────┬──────────────────╮
│ policy_label │ permission_count │
╞══════════════╪══════════════════╡
│ after        │                3 │
│ before       │                4 │
╰──────────────┴──────────────────╯

#### 2. Count of permissions with a wildcard (*) resource, before vs. after
```sql
SELECT   policy_label,
         SUM(CASE WHEN is_wildcard_resource THEN 1 ELSE 0 END) AS wildcard_count
FROM     policy_permissions
GROUP BY policy_label
ORDER BY policy_label;
```

╭──────────────┬────────────────╮
│ policy_label │ wildcard_count │
╞══════════════╪════════════════╡
│ after        │              0 │
│ before       │              4 │
╰──────────────┴────────────────╯

#### 3. Count of granted priv-esc-primitive actions, before vs. after
```sql
SELECT   policy_label,
         SUM(CASE WHEN is_privesc_primitive THEN 1 ELSE 0 END) AS privesc_count
FROM     policy_permissions
GROUP BY policy_label
ORDER BY policy_label;
```
╭──────────────┬───────────────╮
│ policy_label │ privesc_count │
╞══════════════╪═══════════════╡
│ after        │             0 │
│ before       │             3 │
╰──────────────┴───────────────╯

#### 4. The specific list of actions removed between before and after
```sql
SELECT   b.action,
         b.resource,
         b.is_privesc_primitive
FROM     policy_permissions b
LEFT JOIN policy_permissions a
       ON a.action         = b.action
      AND a.policy_label   = 'after'
WHERE    b.policy_label    = 'before'
  AND    a.id IS NULL
ORDER BY b.is_privesc_primitive DESC, b.action;
```

╭───────────────────────┬──────────┬──────────────────────╮
│        action         │ resource │ is_privesc_primitive │
╞═══════════════════════╪══════════╪══════════════════════╡
│ iam:AttachUserPolicy  │ *        │                    1 │
│ iam:CreateAccessKey   │ *        │                    1 │
│ iam:PassRole          │ *        │                    1 │
│ lambda:CreateFunction │ *        │                    0 │
╰───────────────────────┴──────────┴──────────────────────╯
