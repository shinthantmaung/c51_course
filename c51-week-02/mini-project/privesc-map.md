## **Path 1 — iam:AttachUserPolicy (self-attach)**

**Primitive: iam:AttachUserPolicy** — the caller can attach any managed policy to itself (or another user) without a condition limiting which policy ARNs are attachable<br>
**Evidence - `simulate-principal-policy`**:
```console
oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::119590993706:user/privesc_demo \
  --action-names iam:AttachUserPolicy \
  --resource-arns "arn:aws:iam::119590993706:user/privesc_demo" \
  --query 'EvaluationResults[*].[EvalActionName,EvalDecision]' \
  --output table
-------------------------------------
|      SimulatePrincipalPolicy      |
+-----------------------+-----------+
|  iam:AttachUserPolicy |  allowed  |
+-----------------------+-----------+

```

**Evidence - `pmapper`**:
```shell
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ pmapper query 'who can do iam:AttachUserPolicy with *'
user/privesc_demo IS authorized to call action iam:AttachUserPolicy for resource *
```

**What the attacker could ultimately reach**:
Attach the AWS-managed AdministratorAccess policy to privesc_demo itself. After that single API call, the identity has full administrative control over the account. 

---



