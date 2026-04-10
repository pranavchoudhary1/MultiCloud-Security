# Automated Multi-Cloud Security and Compliance Framework

A continuous security posture management pipeline spanning AWS, Azure, and GCP. The framework automates cloud asset discovery, configuration drift detection, compliance verification against CIS and NIST benchmarks, and event-driven threat detection — eliminating manual audit cycles across a multi-cloud estate.

## Overview

As organizations adopt multi-cloud strategies, security teams face fragmented visibility, inconsistent controls, and an audit burden that scales poorly with infrastructure growth. Manual compliance checks are point-in-time and miss drift that happens between cycles.

This project builds a four-layer continuous pipeline that treats security posture as code — defining the desired state, continuously measuring reality against it, and automating remediation when drift is detected.

---

## Architecture

The pipeline is structured as four interconnected layers:

```
Layer 1: Visibility & Assessment
   ScoutSuite (AWS/Azure/GCP) + Prowler (AWS) + Steampipe

Layer 2: Baseline & Enforcement
   Terraform (IaC) + Cloud Custodian (Policy as Code)

Layer 3: Compliance Automation
   Prowler compliance reports + Cloud Custodian policies mapped to CIS/NIST/ISO

Layer 4: Threat Detection & Response
   CloudTrail (AWS) + Azure Monitor + GCP Logging + event-driven alerting
```

All tooling runs from a dedicated Ubuntu 22.04 analysis workstation, authenticated to each cloud provider via their respective CLIs.

---

## Layer 1: Visibility and Assessment

### ScoutSuite — Multi-Cloud Posture Assessment

ScoutSuite performs broad-spectrum security posture assessments across all three providers. It inventories resources and flags misconfigurations against a built-in rule library.

![ScoutSuite AWS Dashboard](screenshots/scoutsuite-aws-dashboard.png)

The AWS assessment shows service-level findings broken down by resource count, rules evaluated, and checks performed. Services with red indicators (CloudTrail, Config, EC2) have active findings requiring review.

Running ScoutSuite against all three providers:

```bash
# AWS
python scout.py aws --report-dir ./reports/aws

# Azure
python scout.py azure --cli --report-dir ./reports/azure

# GCP
python scout.py gcp --user-account --report-dir ./reports/gcp
```

---

### Prowler — CIS Benchmark Compliance

Prowler performs deep compliance checks mapped to CIS AWS Foundations, NIST 800-53, ISO 27001, and additional frameworks. Unlike ScoutSuite which focuses on misconfigurations, Prowler checks specific control requirements.

![Prowler Findings Report](screenshots/prowler-findings-report.png)

Assessment results: 215 total findings across the AWS environment, with 89 passing and 126 failing. High-severity findings include root account active usage, missing IAM password policy controls, and public EC2 exposure.

```bash
prowler aws --output-formats html json csv --output-directory ./reports/prowler
```

The HTML report provides remediation guidance and compliance framework mapping for each finding.

---

## Layer 2: Baseline and Enforcement

### Terraform — Infrastructure as Code Baseline

The secure baseline is defined in Terraform and enforced on deployment. The S3 baseline configuration blocks all public access at the account level.

![Terraform Baseline Plan](screenshots/terraform-s3-baseline.png)

The `terraform plan` output shows the enforcement of S3 public access block settings, converting `block_public_acls`, `block_public_policy`, `ignore_public_acls`, and `restrict_public_buckets` from `false` to `true`. This represents a direct remediation of a common misconfiguration.

See `configs/terraform/` for the full S3 secure baseline module.

---

### Cloud Custodian — Policy as Code

Cloud Custodian enforces real-time policies using a YAML-based policy definition language. Policies run on a schedule or triggered by CloudTrail events.

Example: Auto-remediate public S3 buckets

```yaml
policies:
  - name: s3-block-public-access
    resource: aws.s3
    filters:
      - type: global-grants
        operator: or
        value: [READ, READ_ACP, WRITE, WRITE_ACP, FULL_CONTROL]
    actions:
      - type: set-statements
        statements:
          - Effect: Deny
            Action: "s3:*"
            Principal: "*"
            Condition:
              Bool:
                "aws:SecureTransport": false
```

See `configs/cloud-custodian/` for the full policy library.

---

## Layer 3: Compliance Automation

Prowler and Steampipe are configured to run against CIS, NIST, and ISO frameworks and output structured compliance reports.

![Steampipe Compliance Check](screenshots/steampipe-compliance.png)

Steampipe's compliance dashboard provides a visual pass/fail view per control across all three cloud providers simultaneously, enabling cross-cloud compliance comparison in a single interface.

```bash
# Run CIS AWS benchmark in Steampipe
steampipe check benchmark.cis_v140

# Run NIST 800-53
steampipe check benchmark.nist_800_53_rev_5
```

---

## Layer 4: Threat Detection and Response

### CloudTrail Root Activity Detection

Root account activity in AWS is a high-fidelity indicator of either misconfiguration or active attack. CloudTrail lookup queries surface all root API calls with timestamps and action names.

![CloudTrail Root Activity](screenshots/cloudtrail-root-activity.png)

The output shows root account API calls during the assessment window. In a production environment this would trigger an immediate alert. The Cloud Custodian policy below fires an SNS notification on any root login:

```yaml
policies:
  - name: root-login-alert
    resource: aws.account
    events:
      - source: aws.signin
        event: ConsoleLogin
        ids: "userIdentity.type"
    filters:
      - type: event
        key: "userIdentity.type"
        value: Root
    actions:
      - type: notify
        to:
          - security-team@yourdomain.com
        subject: "CRITICAL: Root account login detected"
        transport:
          type: sns
          topic: arn:aws:sns:us-east-1:ACCOUNT_ID:security-alerts
```

---

## Repository Structure

```
project2-multicloud-security/
├── README.md
├── screenshots/
├── docs/
│   └── setup.md
├── scripts/
│   ├── run-scoutsuite.sh
│   ├── run-prowler.sh
│   └── run-steampipe.sh
└── configs/
    ├── terraform/
    │   └── s3-secure-baseline/
    └── cloud-custodian/
        ├── s3-policies.yaml
        ├── iam-policies.yaml
        └── root-login-alert.yaml
```

---

## Setup Guide

See [docs/setup.md](docs/setup.md) for environment setup including CLI authentication for all three cloud providers and tool installation.

---

## Key Results

- 3 cloud providers assessed in a single continuous pipeline (AWS, Azure, GCP)
- 215 findings surfaced across the AWS environment by Prowler; 126 requiring remediation
- Terraform enforces S3 secure baseline preventing public access misconfiguration on deployment
- Cloud Custodian provides event-driven remediation within seconds of a policy violation
- Root account activity detection with automated alerting via CloudTrail + SNS

---

## Tech Stack

`ScoutSuite` `Prowler` `Steampipe` `Terraform` `Cloud Custodian` `AWS CLI` `Azure CLI` `GCP CLI` `Ubuntu 22.04` `Python 3` `AWS CloudTrail` `AWS Config`

---

## License

This project is for educational and portfolio purposes. No credentials, account IDs, or sensitive cloud configuration data is included in this repository.
