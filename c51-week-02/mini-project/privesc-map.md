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
```console
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ pmapper query 'who can do iam:AttachUserPolicy with *'
user/privesc_demo IS authorized to call action iam:AttachUserPolicy for resource *
```

**What the attacker could ultimately reach**:
Attach the AWS-managed AdministratorAccess policy to privesc_demo itself. After that single API call, the identity has full administrative control over the account. 

---
## **Path 2 — iam:CreateAccessKey (unscoped)**

**Primitive: `iam:CreateAccessKey`** — the caller can mint a durable, long-lived credential for any IAM user, not just itself<br>

**Evidence - `simulate-principal-policy`**:
```console
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::119590993706:user/privesc_demo \         
  --action-names iam:CreateAccessKey \      
  --resource-arns "arn:aws:iam::119590993706:user/some-other-user" \
  --query 'EvaluationResults[*].[EvalActionName,EvalDecision]' \ 
  --output table
------------------------------------
|      SimulatePrincipalPolicy     |
+----------------------+-----------+
|  iam:CreateAccessKey |  allowed  |
+----------------------+-----------+
```

**Evidence - `pmapper`**:
```console
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ pmapper query 'who can do iam:CreateAccessKey with *'     
user/privesc_demo IS authorized to call action iam:CreateAccessKey for resource *
```

**What the attacker could ultimately reach**:
Create a new access key for a more-privileged user (for example, an existing admin user in the account). The attacker then authenticates as that user with the newly minted long-lived key. This is persistence that outlives the original compromise

---
## **Path 3 — `iam:PassRole` without PassedToService + `lambda:CreateFunction`**

**Primitive:**  — iam:PassRole + compute-create (lambda:CreateFunction). Because the policy has no iam:PassedToService condition, the caller can pass any role to Lambda, including roles broader than itself. lambda:CreateFunction is present, so the PassRole permission is usable<br>

**Evidence - `simulate-principal-policy`**:
```console
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::119590993706:user/privesc_demo \
  --action-names iam:PassRole \
  --resource-arns "arn:aws:iam::119590993706:role/LabAdminRole" \
  --query 'EvaluationResults[*].[EvalActionName,EvalDecision]' \
  --output table
-----------------------------
|  SimulatePrincipalPolicy  |
+---------------+-----------+
|  iam:PassRole |  allowed  |
+---------------+-----------+
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::119590993706:user/privesc_demo \
  --action-names lambda:CreateFunction \
  --resource-arns "arn:aws:lambda:us-east-1:119590993706:function:privesc-test" \
  --query 'EvaluationResults[*].[EvalActionName,EvalDecision]' \
  --output table
--------------------------------------
|       SimulatePrincipalPolicy      |
+------------------------+-----------+
|  lambda:CreateFunction |  allowed  |
+------------------------+-----------+
```

**Evidence - `pmapper`**:
```console
(venv) oongyi@debian:~/c51-lab/c51_repository/c51-week-02/mini-project$ pmapper query 'can user/privesc_demo do iam:PassRole with *'  
user/privesc_demo IS authorized to call action iam:PassRole for resource *
```

**What the attacker could ultimately reach**:
1. Create a Lambda function and pass LabAdminRole (which has AdministratorAccess) as its execution role.

2. Upload attacker-controlled code to the function.

3. Invoke the function (or wait for a trigger). The code runs with LabAdminRole’s permissions — full administrator access — and can, for example, attach AdministratorAccess to the original user or create a new admin user




