# Remediation Plan — crunchlabs-secret-hunt

## Prioritization criteria

Rank by **blast radius × exposure duration**:

- *Blast radius* — what the credential can reach if used by an attacker.
- *Exposure* — how long it has been reachable. History-only removal (commit 6/7)
  does **not** count as remediation; the value stays in every clone forever.
  A secret still present in `HEAD` is worse than one only in history.

| # | Finding | Still in HEAD? | Exposed since | Blast radius | Priority |
|---|---|---|---|---|---|
| 4 | GitHub PAT (`ghp_…`, `app/auth.py`) | **yes** | commit 5 | **Very high** — `repo` scope reads every private repo the user can reach → pivots to other secrets | **1** |
| 2 | Postgres URL + password (`app/db.py`) | **yes** | commit 3 (longest live) | High — direct read/write on `ledger` DB, but network-scoped to `db.internal` | **2** |
| 1 | AWS key pair (`app/config.py`) | no (removed c6) | commit 2 → history | High — cloud account: S3 archive, IAM enumeration, possible role assumption | **3** |
| 3 | RSA private key (`keys/deploy_key.pem`) | no (removed c7) | commit 4 → history | Medium — depends on what the matching pubkey authorizes (server SSH / repo deploy key) | **4** |

## Order and rationale

1. **GitHub PAT — revoke now.** Still live in `HEAD` (never fixed), and highest
   blast radius: a `repo`-scoped PAT can clone *every* private repo the user can
   access, including repos containing the other three secrets. This one can turn
   one leak into many.
2. **Postgres password — rotate now.** Still live in `HEAD` and exposed the
   longest of the live findings (since commit 3). Direct data access to the
   ledger; network scope is weak mitigation because CI runners and laptops often
   sit inside/tunneled into the VPC.
3. **AWS key pair — deactivate, monitor, delete.** Removed from `HEAD` at commit
   6 but present in history since commit 2. Big cloud blast radius (S3 archive
   bucket, IAM enumeration), so it outranks the deploy key. Deactivate first,
   watch CloudTrail, then delete.
4. **Deploy key — revoke pubkey, reissue.** History-only (commit 4 → c7) and
   narrowest scope (whatever that single pubkey authorized). Revocation at the
   target (remove from `authorized_keys` / delete repo deploy key) is what
   actually disables it — independent of the private key.

## Rotation actions (per finding)

### 1. GitHub PAT
- Revoke immediately: Settings → Developer settings → Personal access tokens → Revoke.
  (GitHub has no "rotate" — revoke and reissue.)
- Review audit log for pre-revocation activity: clones, pushes, new webhooks,
  deploy keys, workflow changes (attacker persistence hides there).
- Reissue as a **fine-grained PAT** scoped to one repo, minimal permissions — or
  a **GitHub App installation token** so no human-owned long-lived token exists.
- Update every consumer (`~/.config/gh/hosts.yml`, IDE plugins, CI secrets,
  scripts); grep for the token and for the owning username.

### 2. Postgres password
- `ALTER ROLE ledgeruser WITH PASSWORD '<new>'` from an admin session.
- Terminate existing sessions for the role:
  `SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE usename='ledgeruser';`
- Update every consumer — grep for `ledgeruser` and `db.internal`, not just the
  literal password (the URL encodes user, host, and DB).
- Shrink grants: no superuser, no `pg_read_server_files`, no DDL.
- Audit connection logs for `ledgeruser` from unknown hosts during the exposure window.
- Long-term: move to IAM DB auth / TLS client certs; stop embedding credentials
  in connection URLs in source.

### 3. AWS key pair
- `aws iam create-access-key --user-name <user>` (or migrate the workload to an
  **IAM role / STS** so there is no long-lived key at all — the real fix).
- Update every consumer: CI secrets, Secrets Manager / SSM / Vault, k8s Secrets,
  `.env` on hosts. Search org-wide for the old key ID (it's an ID, not a secret).
- **Deactivate first** (`update-access-key --status Inactive`), monitor CloudTrail
  for use, then **delete** (`delete-access-key`).
- Audit CloudTrail for the old key ID in the window before rotation — unexpected
  IP/region ⇒ treat the account as compromised and rotate anything the key could reach.

### 4. RSA deploy key
- **Revoke the public key at the target first** — remove from `authorized_keys`
  or delete the deploy key in the repo settings. Revocation does not depend on
  the private key.
- Reissue: prefer **ed25519** (`ssh-keygen -t ed25519`), or RSA-4096 if policy
  requires. Scope the new deploy key to a single repo / single host.
- Store the new private key in a secret manager or CI secret — never in the repo.
- Verify the new key works, then confirm the old one is rejected.
- Audit `auth.log` / GitHub audit log for the old key's fingerprint / pushes.
- If it was a TLS key: reissue cert, deploy, revoke old cert (OCSP/CRL).

## Preventive controls

Two layers so this class of leak cannot land again in this repo:

### Layer 1: Pre-commit hook (developer-side, catches before commit)

`.pre-commit-config.yaml`:

```yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.18.4
    hooks:
      - id: gitleaks
```
Each developer runs once per clone:
```bash
pre-commit install
```

From then on, git commit runs `gitleaks protect --staged` and aborts the commit if the staged diff matches any secret rule. The offending value never becomes a commit, so it never enters history.

Pair it with .gitignore so the files most likely to hold secrets aren't even staged by accident:
```gitignore
.env
.env.*
*.pem
*.p12
*key*.json
.aws/
```

Limits: hooks can be skipped (git commit --no-verify), aren't installed by default on fresh clones, and don't run for commits made through the GitHub web UI. That's why Layer 2 exists.

### Layer 2 — CI gate (server-side, cannot be skipped)

`.github/workflows/secret-scan.yml`:

```yaml
name: secret-scan

on:
  push:
    branches: [main]
  pull_request:

jobs:
  gitleaks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0        # REQUIRED — scans full history, not just HEAD
      - uses: gitleaks/gitleaks-action@v2
        env:
          GITLEAKS_LICENSE: ${{ secrets.GITLEAKS_LICENSE }}
```

### Layer 3 — Design control (removes the root cause)

All four leaks were the same failure: a credential written into source. No scanner fixes that; it has to stop being possible by design.

    - Store DATABASE_URL, AWS credentials, and API tokens in a secret manager (AWS Secrets Manager, SSM Parameter Store, Vault) or CI secrets.

    - Inject at runtime as environment variables. Commit 6's os.environ["AWS_ACCESS_KEY_ID"] is the correct shape — apply that pattern to all credentials, from the first commit, regardless of whether the repo is private.

    - Prefer short-lived credentials where the platform offers them: IAM roles / STS instead of long-lived AWS keys, GitHub App installation tokens instead of PATs, IAM DB auth instead of DB passwords. A leaked short-lived token expires; a leaked static key doesn't.
