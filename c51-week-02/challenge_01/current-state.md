#### **apparent current policy of legacy-svc-etl**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ETLWriteRaw",
      "Effect": "Allow",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::crunchlabs-raw/*"
    },
    {
      "Sid": "ETLWriteDynamo",
      "Effect": "Allow",
      "Action": "dynamodb:PutItem",
      "Resource": "arn:aws:dynamodb:us-east-1:100200300400:table/etl-*"
    },
    {
      "Sid": "OverPrivilegedIAM",
      "Effect": "Allow",
      "Action": [
        "iam:ListUsers",
        "iam:DeleteUser",
        "iam:DeleteAccessKey",
        "iam:DetachUserPolicy",
        "iam:DeletePolicyVersion"
      ],
      "Resource": "*"
    },
    {
      "Sid": "OverPrivilegedEC2",
      "Effect": "Allow",
      "Action": "ec2:RunInstances",
      "Resource": [
        "arn:aws:ec2:us-east-1:100200300400:instance/*",
        "arn:aws:ec2:us-east-1:100200300400:volume/*",
        "arn:aws:ec2:us-east-1:100200300400:network-interface/*",
        "arn:aws:ec2:us-east-1:100200300400:security-group/*",
        "arn:aws:ec2:us-east-1:100200300400:subnet/*",
        "arn:aws:ec2:us-east-1:100200300400:image/*",
        "arn:aws:ec2:us-east-1:100200300400:key-pair/*"
      ]
    },
    {
      "Sid": "OverPrivilegedCloudTrail",
      "Effect": "Allow",
      "Action": "cloudtrail:LookupEvents",
      "Resource": "*"
    }
  ]
}
```

- **Notes**: The actual policy might be scoped only broader than this. For RunInstances call, I added other resources than instance/* since apparently it needs more. 
- **Iffy Permissions**: routine etl job should never have to perform "ListUsers" or "RunInstances". Even though it  was used to perform incidence response, a normal etl job should never have admin-level IAM permissions. We should have a separate dedicated MFA-protected user account for break-glass incidence response scenario. 
