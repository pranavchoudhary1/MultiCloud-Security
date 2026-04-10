#!/bin/bash
# run-scoutsuite.sh
# Runs ScoutSuite against all three cloud providers and saves HTML reports.
# Requires: AWS CLI, Azure CLI, GCP CLI all authenticated before running.

set -e

REPORT_DIR="./reports/scoutsuite"
mkdir -p "$REPORT_DIR"

echo "[*] Activating ScoutSuite virtual environment..."
source scoutsuite-env/bin/activate

echo "[*] Running ScoutSuite against AWS..."
python scout.py aws \
  --report-dir "$REPORT_DIR/aws" \
  --exceptions ./configs/scoutsuite-exceptions.json 2>&1 | tee "$REPORT_DIR/aws-run.log"

echo "[*] Running ScoutSuite against Azure..."
python scout.py azure \
  --cli \
  --report-dir "$REPORT_DIR/azure" 2>&1 | tee "$REPORT_DIR/azure-run.log"

echo "[*] Running ScoutSuite against GCP..."
python scout.py gcp \
  --user-account \
  --report-dir "$REPORT_DIR/gcp" 2>&1 | tee "$REPORT_DIR/gcp-run.log"

echo "[+] ScoutSuite complete. Reports in $REPORT_DIR"
echo "[+] Open the HTML files in a browser to view results."
