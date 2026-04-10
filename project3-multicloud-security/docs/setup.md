# Setup Guide

All tooling runs from a dedicated Ubuntu 22.04 LTS workstation. Using a VM isolates the security toolchain and ensures a consistent, reproducible environment.

---

## Prerequisites

- Ubuntu 22.04 LTS (VM or physical)
- AWS account with IAM credentials (ReadOnlyAccess minimum for scanning; AdministratorAccess for Terraform apply)
- Azure subscription with CLI access
- GCP project with CLI access
- Python 3.10+
- Node.js 18+ (for Steampipe plugins)

---

## Step 1: Install Cloud CLIs

```bash
# AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip && sudo ./aws/install
aws configure  # enter access key, secret, region

# Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
az login --use-device-code

# GCP CLI
curl https://sdk.cloud.google.com | bash
exec -l $SHELL
gcloud init
gcloud auth application-default login
```

---

## Step 2: Install ScoutSuite

```bash
sudo apt install python3-pip python3-venv -y
python3 -m venv scoutsuite-env
source scoutsuite-env/bin/activate
pip install scoutsuite
```

Run an AWS assessment:

```bash
python scout.py aws --report-dir ./reports/aws
# Open the generated HTML report in a browser
```

---

## Step 3: Install Prowler

```bash
pip install prowler
prowler aws --list-checks  # verify installation
prowler aws --output-formats html json --output-directory ./reports/prowler
```

For Azure:

```bash
prowler azure --sp-env-auth --output-formats html json --output-directory ./reports/prowler-azure
```

---

## Step 4: Install Steampipe

```bash
sudo /bin/sh -c "$(curl -fsSL https://raw.githubusercontent.com/turbot/steampipe/main/install.sh)"

# Install cloud provider plugins
steampipe plugin install aws azure gcp

# Run CIS AWS benchmark
steampipe check benchmark.cis_v140
```

---

## Step 5: Install Terraform

```bash
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform -y
```

Navigate to `configs/terraform/s3-secure-baseline/` and run:

```bash
terraform init
terraform plan
terraform apply
```

---

## Step 6: Install Cloud Custodian

```bash
python3 -m venv custodian-env
source custodian-env/bin/activate
pip install c7n c7n-azure c7n-gcp

# Run a policy
custodian run --output-dir ./output configs/cloud-custodian/s3-policies.yaml
```

---

## Authentication Notes

- Never commit AWS access keys, Azure credentials, or GCP service account keys to this repository
- Use environment variables or IAM roles where possible
- For read-only scanning, a dedicated scanner IAM user with `ReadOnlyAccess` is sufficient
- Terraform operations require broader permissions scoped to only the resources being managed
