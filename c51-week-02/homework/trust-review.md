1. 
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::100200300400:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
      },
      "StringLike": {
        "token.actions.githubusercontent.com:sub": "repo:crunchlabs-org/crunchlabs-api:ref:refs/heads/*"
      }
    }
  }]
}
```

**Security tradeoff**: this will allow any branch not just main and develop to assume the role

---

2. 
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::100200300400:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
      },
      "StringLike": {
        "token.actions.githubusercontent.com:sub": "repo:crunchlabs-org/crunchlabs-api:pull_request"
      }
    }
  }]
}
```

**Note**: We can't restrict pull requests to main only on IAM trust policy. It has to be enforced on workflow-level. <br>
**Why giving deploy permissions to pull request is bad**:
- Anyone who can open a PR can trigger the path — on public repos that can include external fork authors; on private repos it includes contributors.

- The PR job runs untrusted PR code — the merge ref contains code from the PR, which may be malicious or unreviewed.

- Unmerged code gets deploy credentials — a malicious workflow change or script in the PR can call AWS, exfiltrate credentials, or modify infrastructure before review/merge.

- PR refs are ephemeral and not proof of review — refs/pull/*/merge does not mean “approved and merged to main.”

- `pull_request_target` is especially dangerous because it runs in the base-repo context and can expose secrets/OIDC to PR-controlled code.
