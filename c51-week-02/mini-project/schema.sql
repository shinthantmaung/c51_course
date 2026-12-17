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
