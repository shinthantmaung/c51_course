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
**Notes**: `ledger db` encryption/decryption is done by managed service so permissions belong to that service while in **SSE-KMS**, S3 performs encryption/decrytion even though the permissions themselves belong to the identity it is performing in behalf of. 
