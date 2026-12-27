# Crunch Ledger — Key Hierarchy (challenge-01)

```mermaid
flowchart TD
    ROOT["<b>Root of trust: cloud KMS HSM-backed root keys</b><br/>(provider-managed, never leave the HSM)"]

    CMK_DB["<b>CMK: ledger-db-key</b><br/>(data class: restricted)<br/>Consumers: ledger-db (volume), DB backup/snapshot job"]
    CMK_BANK["<b>CMK: ledger-bank-metadata-key</b><br/>(data class: restricted, field-level; most sensitive)<br/>Consumers: ledger-api only (app-layer encrypt/decrypt before DB)"]
    CMK_RECEIPTS["<b>CMK: ledger-receipts-key</b><br/>(data class: confidential)<br/>Consumers: ledger-api, ledger-receipts-bucket"]
    CMK_EXPORTS["<b>CMK: ledger-exports-key</b><br/>(data class: confidential, short-lived)<br/>Consumers: ledger-export-service, ledger-exports-bucket"]
    CMK_ANALYTICS["<b>CMK: ledger-analytics-key</b><br/>(data class: internal, de-identified)<br/>Consumers: ledger-analytics-warehouse (ingest/query)"]
    CMK_AUDIT["<b>CMK: ledger-audit-key</b><br/>(data class: restricted, security team only, no delete)<br/>Consumers: logging sidecar (write), ledger-audit-log (WORM), security team (read)"]

    DK_DB["Data key<br/>(per DB volume/table)"]
    DK_BANK["Data key<br/>(per field/record envelope)"]
    DK_RECEIPTS["Data key<br/>(per S3 object, envelope-encrypted)"]
    DK_EXPORTS["Data key<br/>(per export object, envelope-encrypted)"]
    DK_ANALYTICS["Data key<br/>(per warehouse table/volume)"]
    DK_AUDIT["Data key<br/>(per audit segment/object)"]

    ROOT --> CMK_DB
    ROOT --> CMK_BANK
    ROOT --> CMK_RECEIPTS
    ROOT --> CMK_EXPORTS
    ROOT --> CMK_ANALYTICS
    ROOT --> CMK_AUDIT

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


