#!/bin/bash
# run-prowler.sh
# Runs Prowler against AWS and Azure and outputs HTML + JSON reports.
# Requires: Prowler installed (pip install prowler), AWS and Azure CLIs authenticated.

set -e

REPORT_DIR="./reports/prowler"
mkdir -p "$REPORT_DIR"

echo "[*] Running Prowler against AWS (all checks)..."
prowler aws \
  --output-formats html json csv \
  --output-directory "$REPORT_DIR/aws" \
  --log-level ERROR 2>&1 | tee "$REPORT_DIR/aws-run.log"

echo "[*] Running Prowler AWS CIS benchmark only..."
prowler aws \
  --compliance cis_level1_aws \
  --output-formats html json \
  --output-directory "$REPORT_DIR/aws-cis" \
  --log-level ERROR

echo "[*] Running Prowler AWS NIST 800-53 benchmark..."
prowler aws \
  --compliance nist_800_53_revision_5_aws \
  --output-formats html json \
  --output-directory "$REPORT_DIR/aws-nist" \
  --log-level ERROR

echo "[*] Running Prowler against Azure..."
prowler azure \
  --sp-env-auth \
  --output-formats html json \
  --output-directory "$REPORT_DIR/azure" \
  --log-level ERROR 2>&1 | tee "$REPORT_DIR/azure-run.log"

echo "[+] Prowler complete. Reports saved to $REPORT_DIR"
echo ""
echo "Summary:"
echo "  AWS findings: $(cat $REPORT_DIR/aws/*.json 2>/dev/null | python3 -c 'import json,sys; data=json.load(sys.stdin); print(len(data))' 2>/dev/null || echo 'see HTML report')"
