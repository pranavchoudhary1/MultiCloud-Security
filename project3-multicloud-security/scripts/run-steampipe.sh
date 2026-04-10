#!/bin/bash
# run-steampipe.sh
# Runs Steampipe compliance benchmarks across AWS, Azure, and GCP.
# Requires: Steampipe installed with aws, azure, and gcp plugins.

set -e

REPORT_DIR="./reports/steampipe"
mkdir -p "$REPORT_DIR"

echo "[*] Checking Steampipe plugin status..."
steampipe plugin list

echo ""
echo "[*] Running AWS CIS v1.4.0 benchmark..."
steampipe check benchmark.cis_v140 \
  --output json > "$REPORT_DIR/aws-cis-v140.json" 2>&1
echo "[+] AWS CIS complete"

echo "[*] Running AWS NIST 800-53 rev 5..."
steampipe check benchmark.nist_800_53_rev_5 \
  --output json > "$REPORT_DIR/aws-nist-800-53.json" 2>&1
echo "[+] AWS NIST complete"

echo "[*] Running Azure CIS v1.3.0 benchmark..."
steampipe check benchmark.cis_v130 \
  --output json > "$REPORT_DIR/azure-cis-v130.json" 2>&1
echo "[+] Azure CIS complete"

echo "[*] Running GCP CIS v1.2.0 benchmark..."
steampipe check benchmark.cis_v120 \
  --output json > "$REPORT_DIR/gcp-cis-v120.json" 2>&1
echo "[+] GCP CIS complete"

echo ""
echo "[+] All benchmarks complete. Results in $REPORT_DIR"
echo "[*] To view interactive dashboard, run: steampipe dashboard"
