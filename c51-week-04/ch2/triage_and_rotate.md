## Triage

| # | Finding | File / commit | Classification |
|---|---------|---------------|----------------|
| 1 | AWS key pair | `app/config.py @ c2` | open |
| 2 | Postgres URL + password | `app/db.py @ c3` | open |
| 3 | RSA private key | `keys/deploy_key.pem @ c4` | open |
| 4 | GitHub PAT (ghp_…) | `app/auth.py @ c5` | open |

---

## Rotation — what each means in real life

1. AWS key pair — AKIA… + secret, still valid.

    - Create new key (aws iam create-access-key) — or better, migrate to an IAM role/STS and drop long-lived keys entirely.

    - Update every consumer: CI secrets, secret manager, k8s Secrets, .env, hardcoded copies (grep the old key ID org-wide).

    - Deactivate old key first (update-access-key --status Inactive), monitor CloudTrail for use, then delete.

    - Audit CloudTrail for the old key ID pre-rotation — unexpected IP/region ⇒ treat account as compromised.

2. Postgres URL + password — worst of the four: still in HEAD.

    - ALTER ROLE ledgeruser WITH PASSWORD '<new>' from an admin session.

    - Update all consumers (grep ledgeruser and db.internal, not just the password).

    - Kill live sessions: pg_terminate_backend(...) for that role.

    - Shrink grants — no superuser, no pg_read_server_files.

    - Long-term fix: IAM DB auth or TLS client certs; never embed creds in a URL in source.

    - Audit connection logs for unknown hosts.

3. RSA private key — deploy_key.pem, revoked? no.

    - Revoke the public key first — that's what disables access (authorized_keys on the target, or delete the deploy key on GitHub). Revocation doesn't need the private key.

    - Reissue: prefer ed25519 (or RSA-4096 if policy requires), install new pubkey, store new private key in secret manager/CI secret, scoped to one repo.

    - Verify new key works, confirm old one rejected.

    - Audit auth.log / GitHub audit log for the old key's fingerprint.

    - If it was a TLS key: reissue cert, deploy, revoke old cert (OCSP/CRL).

4. GitHub PAT — ghp_…, still in HEAD.

    - Revoke immediately (GitHub has no "rotate" — revoke + reissue). UI: Settings → Developer settings → PATs → Revoke.

    - Check audit log for pre-revocation activity — repo scope can read every private repo the user can reach, so this can pivot to other secrets.

    - Reissue as fine-grained PAT (one repo, minimal scopes) or a GitHub App token — no human-owned long-lived token.

    - Update all consumers (~/.config/gh/hosts.yml, IDE plugins, CI secrets).

    - Audit for persistence: new webhooks, deploy keys, workflow changes.

