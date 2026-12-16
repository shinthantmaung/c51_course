## **Path 1 — iam:AttachUserPolicy (self-attach)**

**Primitive: iam:AttachUserPolicy** — the caller can attach any managed policy to itself (or another user) without a condition limiting which policy ARNs are attachable<br>
**Evidence**
`simulate-principal-policy`:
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

