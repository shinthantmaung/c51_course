# legacy-svc-etl Policy Changes

| Permission | Present before? | Present after? | Reason for the change |
|---|---|---|---|
| `s3:PutObject` on `crunchlabs-raw/*` | Yes | Yes | Legitimate ETL write; retain |
| `dynamodb:PutItem` on `etl-*` tables | Yes | Yes | Legitimate ETL write; retain |
| `iam:ListUsers` | Yes | No | Recon capability; not needed by ETL |
| `ec2:RunInstances` | Yes | No | Resource-abuse risk; not needed by ETL |
| `iam:DeleteUser` | Yes | No | Destructive IAM; cleanup should use a responder role |
| `iam:DeleteAccessKey` | Yes | No | Destructive IAM; not needed by ETL |
| `iam:DetachUserPolicy` | Yes | No | Destructive IAM; not needed by ETL |
| `iam:DeletePolicyVersion` | Yes | No | Self-modification/evidence risk; not needed |
| `cloudtrail:LookupEvents` | Yes | No | Investigation should use a separate security principal |
| `iam:CreatePolicyVersion` / `iam:SetDefaultPolicyVersion` | Unknown / possibly | No | If present, enables privilege escalation|


