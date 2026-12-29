# ─────────────────────────────────────────────────────────────
# Commit 1 — scaffold
# ─────────────────────────────────────────────────────────────
cat > README.md <<'EOF'
# crunchlabs-secret-hunt

Small internal ledger service used for secret-scanning practice.
EOF

cat > requirements.txt <<'EOF'
psycopg2-binary==2.9.9
requests==2.32.3
EOF

git add .
git commit -m "Initial scaffold: README and requirements"

# ─────────────────────────────────────────────────────────────
# Commit 2 — secret #1: AWS-key-shaped string in app/config.py
# ─────────────────────────────────────────────────────────────
mkdir -p app

cat > app/config.py <<'EOF'
# AWS configuration for the ledger worker.
# NOTE: temporary — will move to env vars later.

AWS_ACCESS_KEY_ID     = "AKIAIOSFODNN7EXAMPLE"
AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
AWS_REGION            = "us-east-1"
S3_BUCKET             = "crunchlabs-ledger-archive"
EOF

git add .
git commit -m "Add AWS configuration module"

# ─────────────────────────────────────────────────────────────
# Commit 3 — secret #2: DB URL with embedded password in app/db.py
# ─────────────────────────────────────────────────────────────
cat > app/db.py <<'EOF'
import psycopg2

DATABASE_URL = "postgresql://ledgeruser:Tr0ub4dor%263@db.internal:5432/ledger"


def connect():
    """Return a live connection to the ledger database."""
    return psycopg2.connect(DATABASE_URL)
EOF

git add .
git commit -m "Add database connection helper"

# ─────────────────────────────────────────────────────────────
# Commit 4 — secret #3: fake private key block in keys/deploy_key.pem
# ─────────────────────────────────────────────────────────────
mkdir -p keys

cat > keys/deploy_key.pem <<'EOF'
-----BEGIN RSA PRIVATE KEY-----
MIIEowIBAAKCAQEA1a2b3c4d5e6f7g8h9i0j1k2l3m4n5o6p7q8r9s0t1u2v3w4x
5y6z7A8B9C0D1E2F3G4H5I6J7K8L9M0N1O2P3Q4R5S6T7U8V9W0X1Y2Z3a4b5c6d7e8f
9g0h1i2j3k4l5m6n7o8p9q0r1s2t3u4v5w6x7y8z9A0B1C2D3E4F5G6H7I8J9K0L
-----END RSA PRIVATE KEY-----
EOF

git add .
git commit -m "Add deployment key (temporary, will rotate)"

# ─────────────────────────────────────────────────────────────
# Commit 5 — secret #4: generic high-entropy token in app/auth.py
# ─────────────────────────────────────────────────────────────
cat > app/auth.py <<'EOF'
import requests

# Shared token for the internal reporting API.
REPORTING_API_TOKEN = "ghp_FAKEFAKEFAKEFAKEFAKEFAKEFAKEFAKEFAKEFAKE"

API_BASE = "https://reports.crunchlabs.internal"


def fetch_report(report_id: str) -> dict:
    r = requests.get(
        f"{API_BASE}/v1/reports/{report_id}",
        headers={"Authorization": f"Bearer {REPORTING_API_TOKEN}"},
        timeout=10,
    )
    r.raise_for_status()
    return r.json()
EOF

git add .
git commit -m "Add reporting API client with bearer auth"

# ─────────────────────────────────────────────────────────────
# Commit 6 — "fix" secret #1: read AWS creds from env instead of hardcode
#   (secret #1 remains in commit 2's history)
# ─────────────────────────────────────────────────────────────
cat > app/config.py <<'EOF'
import os

AWS_ACCESS_KEY_ID     = os.environ["AWS_ACCESS_KEY_ID"]
AWS_SECRET_ACCESS_KEY = os.environ["AWS_SECRET_ACCESS_KEY"]
AWS_REGION            = os.environ.get("AWS_REGION", "us-east-1")
S3_BUCKET             = os.environ.get("S3_BUCKET", "crunchlabs-ledger-archive")
EOF

git add .
git commit -m "Read AWS credentials from environment instead of hardcoding"

# ─────────────────────────────────────────────────────────────
# Commit 7 — "fix" secret #3: delete the deploy key file
#   (the PEM block remains in commit 4's history)
# ─────────────────────────────────────────────────────────────
git rm keys/deploy_key.pem
git commit -m "Remove temporary deployment key (rotated)"

# ─────────────────────────────────────────────────────────────
# Commit 8 — tests / housekeeping
# ─────────────────────────────────────────────────────────────
mkdir -p tests

cat > tests/test_smoke.py <<'EOF'
def test_modules_import():
    import app.config
    import app.db
    import app.auth
EOF

git add .
git commit -m "Add smoke test for module imports"
