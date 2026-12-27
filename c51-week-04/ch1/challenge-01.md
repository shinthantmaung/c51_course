# 1. Crunch Ledger — Key Hierarchy 

```mermaid
flowchart TD
    ROOT["<b>Root of trust: cloud KMS HSM-backed root keys</b><br/>(provider-managed, never leave the HSM)"]

    CMK_DB["<b>CMK: ledger-db-key</b><br/>(restricted)<br/>Enc: ledger-db storage service<br/>Dec: ledger-db storage service<br/>+ backup/snapshot service"]
    CMK_BANK["<b>CMK: ledger-bank-metadata-key</b><br/>(restricted, most sensitive)<br/>Enc: ledger-api (on write)<br/>Dec: ledger-api (on read)"]
    CMK_RECEIPTS["<b>CMK: ledger-receipts-key</b><br/>(confidential)<br/>Enc: S3 via ledger-api<br/>Dec: S3 via ledger-api"]
    CMK_EXPORTS["<b>CMK: ledger-exports-key</b><br/>(confidential, short-lived)<br/>Enc: S3 via ledger-export-service<br/>Dec: S3 via ledger-export-service"]
    CMK_ANALYTICS["<b>CMK: ledger-analytics-key</b><br/>(internal, de-identified)<br/>Enc: nightly ingest job<br/>Dec: analytics query role"]
    CMK_AUDIT["<b>CMK: ledger-audit-key</b><br/>(restricted, no delete)<br/>Enc: logging sidecar (encrypt-only)<br/>Dec: security team (decrypt-only)"]

    DK_DB["Data key<br/>(per DB volume)"]
    DK_BANK["Data key<br/>(per sensitive field/row)"]
    DK_RECEIPTS["Data key<br/>(per S3 object)"]
    DK_EXPORTS["Data key<br/>(per export object)"]
    DK_ANALYTICS["Data key<br/>(per warehouse volume)"]
    DK_AUDIT["Data key<br/>(per audit segment)"]

    ROOT --> CMK_DB & CMK_BANK & CMK_RECEIPTS & CMK_EXPORTS & CMK_ANALYTICS & CMK_AUDIT
    CMK_DB --> DK_DB
    CMK_BANK --> DK_BANK
    CMK_RECEIPTS --> DK_RECEIPTS
    CMK_EXPORTS --> DK_EXPORTS
    CMK_ANALYTICS --> DK_ANALYTICS
    CMK_AUDIT --> DK_AUDIT

    classDef root fill:#1e3a8a,stroke:#93c5fd,stroke-width:2px,color:#ffffff;
    classDef cmk fill:#dbeafe,stroke:#1d4ed8,stroke-width:2px,color:#1e3a8a;
    classDef dk fill:#bfdbfe,stroke:#60a5fa,stroke-width:1px,color:#1e3a8a;
    class ROOT root;
    class CMK_DB,CMK_BANK,CMK_RECEIPTS,CMK_EXPORTS,CMK_ANALYTICS,CMK_AUDIT cmk;
    class DK_DB,DK_BANK,DK_RECEIPTS,DK_EXPORTS,DK_ANALYTICS,DK_AUDIT dk;
```
**Notes**: `ledger db` encryption/decryption is done by managed service so permissions belong to that service while in **SSE-KMS**, S3 itself performs encryption/decrytion even though the permissions themselves belong to the identity it is performing in behalf of. 

# 2. Identites and Permissions For Each CMK

`ledger-db-key` — Protects the Postgres volume, snapshots, and backups: accounts, transactions, and the ciphertext/wrapped-DEK columns. Encrypt/GenerateDataKey + Decrypt: ledger-db storage service role and backup/snapshot role only (ledger-api gets neither). Metadata/audit only: security/audit role (DescribeKey, ListAliases, CloudTrail). If the key-admin role is compromised: attacker can grant itself Decrypt and read all non-bank-field DB data plus wrapped bank-metadata DEKs, or disable the key and take the DB offline. Contained to the DB domain; bank-metadata fields remain ciphertext under their own CMK.<br>
`ledger-bank-metadata-key` — Protects linked-bank-account metadata columns (most sensitive), app-layer per-row envelope encryption. Encrypt/GenerateDataKey + Decrypt: ledger-api only. Metadata/audit only: security/audit role; any emergency decrypt needs separate break-glass. If the key-admin role is compromised: attacker can grant itself Decrypt and expose all bank metadata if it also has DB read access, or disable the key and break bank-metadata reads/writes. Contained to bank metadata; no other CMK domain is exposed. This is the highest-impact single-CMK compromise.<br>
`ledger-receipts-key` — Protects receipt images/PDFs in ledger-receipts-bucket. Encrypt/GenerateDataKey + Decrypt: ledger-api’s role. Metadata/audit only: security/audit role. If the key-admin role is compromised: attacker can grant itself Decrypt and, with bucket read, read all receipts; or disable the key and break uploads/downloads. Contained to the receipts bucket.<br>
`ledger-exports-key` — Protects transaction-history CSVs in ledger-exports-bucket (24h lifecycle). Encrypt/GenerateDataKey + Decrypt: ledger-export-service role only; users get presigned links. Metadata/audit only: security/audit role. If the key-admin role is compromised: attacker can grant itself Decrypt and read all exports currently present (bounded by 24h retention), or disable the key and break export generation/downloads. Contained to exports; provided the job strips bank metadata before writing.<br>
`ledger-analytics-key` — Protects the de-identified transaction copy in `ledger-analytics-warehouse`. Encrypt/GenerateDataKey: nightly ingest job role. Decrypt: analytics query role/warehouse service. Metadata/audit only: security/audit role; analytics team gets no key-admin. If the key-admin role is compromised: attacker can grant itself Decrypt and read the whole warehouse copy, or disable the key and break ingest/queries. Contained to the warehouse; risk is re-identification only if de-identification is flawed.<br>
`ledger-audit-key` — Protects the write-once audit trail in ledger-audit-log. Encrypt/GenerateDataKey: logging sidecar (encrypt-only). Decrypt: security-team investigation role (decrypt-only). Metadata/audit only: compliance role (DescribeKey, GetKeyPolicy, CloudTrail). If the key-admin role is compromised: attacker can grant itself Decrypt and read the full audit trail, disable the key to create an audit gap, or weaken key-policy/deletion protections. Object-lock protects stored objects but not key-policy changes. Contained to the audit domain, but confidentiality/integrity of the audit trail itself is broken — hence the strictest key-admin separation and deletion protection.

# 3. Rejected Trade-offs

**First Rejected trade-off**: one shared ledger-data-key for ledger-db, ledger-exports-bucket, and ledger-analytics-warehouse. All three hold transaction data, so sharing one CMK would cut the key count from three to one and simplify rotation, policy, and auditing.

Rejected because a CMK’s key policy is per-key, not per-principal-scenario. One shared key means ledger-export-service (Decrypt on exports), the analytics query role (Decrypt on warehouse), and the DB storage service role (Decrypt on volume) all sit under the same policy and the same controlling role. Any one of those principals — or the shared key-admin role — could then decrypt ciphertext from any of the three domains if it obtained it, and a single key disable/deletion would break DB, nightly exports, and analytics at once.

**Second rejected trade-off**: giving ledger-api Decrypt on ledger-exports-key so it could mint presigned export links itself. Saves one service-to-service call, but widens ledger-api’s decrypt surface to every user’s export and puts export key access behind the public-facing service. Kept export key access on ledger-export-service only.

# 4. should ledger-analytics-warehouse use its own key, or reuse ledger-db's key?

No, they should not use the same shared key. Even though the data is similar, analytics is guranteed to only process de-identified data. Using the same shared key means the analytics would be able to decrypt the db's user account data attached to transaction history. 

# 5. A rotation and deletion note for the ledger-audit-log key

**Rotation**: Rotate via KMS key versions/alias. Never re-encrypt WORM objects; keep old versions Decrypt-enabled for full retention. Disabling an old version = deletion; govern it as such.<br>

**Deletion/disable**: Explicitly deny DisableKey and ScheduleKeyDeletion to all standing roles for the retention period. Destruction after retention requires dual-control break-glass (security + legal/compliance), logged out-of-band; legal hold overrides expiry.<br>

**Why stricter**: This key protects the evidence used to investigate misuse of every other key. Compromising its admin role lets an attacker blind investigations or erase evidence. Its controlling role must be disjoint from all other CMK admins and audit readers, and no single person may disable/delete it.


