# Multi-cloud IaC: Learn Day by Day (AWS + GCP + Azure)

For: TechUdaan (2-person learning team). Rule: **₹0 spend**. Same step on all three clouds, side by side, every day.

## Free money you get (checked Dec 2026)

| Cloud | What new accounts get | Clock | When it ends |
|-------|----------------------|-------|--------------|
| AWS | Free plan: $100 credit + up to $100 more for doing "Explore AWS" tasks, plus Always Free services | **6 months** | Account is suspended, not billed, unless you click "Upgrade to Paid". Don't upgrade. |
| GCP | $300 credit + Free Tier (e2-micro VM and 5 GB storage only in us-central1, us-west1, us-east1) | **90 days** | Resources stop. Not billed unless you click "Upgrade". Don't upgrade. |
| Azure | $200 credit + 12 months of selected free services | **30 days** for the credit | Spending limit blocks charges until you choose pay-as-you-go. Don't remove the spending limit. |

**Azure is the shortest clock (30 days).** Plan to finish Days 0 to 15 within 30 days of creating the Azure account (one day every 1 to 2 days is fine). If you have a college email, Azure for Students ($100, no card, 12 months) is a better option.

Sources: [AWS Free Tier FAQ](https://aws.amazon.com/free/faqs/), [Google Cloud free program](https://docs.cloud.google.com/free), [Azure free account terms](https://azure.microsoft.com/en-in/offers/ms-azr-0044p/).

## Regions we use

| Cloud | Default | Why |
|-------|---------|-----|
| AWS | `ap-south-1` (Mumbai) | Free plan credits work in every region |
| GCP | `asia-south1` (Mumbai) for credit-funded labs, `us-central1` for Always-Free VM/bucket | GCP Always Free is US-only |
| Azure | `centralindia` (Pune) | Free services available there |

## Same concept, three names

| Concept | AWS | GCP | Azure |
|---------|-----|-----|-------|
| Billing/isolation boundary | Account | Project (under a Billing Account) | Subscription + Resource Group |
| Identity for humans | IAM user / IAM Identity Center | Google account | Entra ID user |
| Identity for Terraform/CI | IAM role (or IAM user keys for labs) | Service account | Service principal / managed identity |
| CLI | `aws` | `gcloud` | `az` |
| Terraform provider | `hashicorp/aws` | `hashicorp/google` | `hashicorp/azurerm` |
| Private network | VPC | VPC (global) | VNet |
| Firewall | Security Group / NACL | VPC firewall rule | NSG |
| VM | EC2 | Compute Engine | Virtual Machine |
| Object storage | S3 | Cloud Storage (GCS) | Blob Storage (Storage Account) |
| Serverless functions | Lambda | Cloud Run functions | Azure Functions |
| Managed Kubernetes | EKS | GKE | AKS |
| Monitoring | CloudWatch | Cloud Monitoring/Logging | Azure Monitor |
| Secrets | SSM Parameter Store / Secrets Manager | Secret Manager | Key Vault |
| Terraform remote state | S3 (native lockfile) | GCS | Storage Account blob |

## Roadmap

| Day | Topic (done on AWS, GCP and Azure) | Free-tier note |
|-----|-----------------------------------|----------------|
| 0 | [Accounts, MFA, budget alerts, CLIs, Terraform, verify login](day-00-setup/README.md) | Creates nothing billable |
| 1 | Cloud basics: regions, zones, account/project/subscription, resource groups, IAM mental model | Console + CLI only |
| 2 | Identity for Terraform: least-privilege IAM user/role, service account, service principal | Free |
| 3 | Object storage by CLI, then by Terraform (S3, GCS, Blob) | Free within limits |
| 4 | Terraform basics across 3 providers: variables, outputs, locals, one repo layout | Reuses [AWS Day 1](../terraform/day-1-writing-terraform-code/README.md) |
| 5 | Networking: VPC / VPC / VNet, subnets, firewall rules | VPCs are free; **no NAT gateway** (bills hourly) |
| 6 | Compute: one small VM + nginx (t3.micro / e2-micro in us-central1 / B1s) | Destroy same day |
| 7 | Terraform state: remote backend + locking in each cloud | Pennies, covered by credits |
| 8 | Modules: write a `network` module per cloud, compare | Free |
| 9 | Multi-environment: tfvars, workspaces, naming/tagging standards | Free |
| 10 | Secrets and sensitive values: Parameter Store / Secret Manager / Key Vault | Small, covered by credits |
| 11 | Monitoring and alerts: CloudWatch / Cloud Monitoring / Azure Monitor | Free tier |
| 12 | CI/CD: GitHub Actions `terraform plan` with OIDC to all three (no stored keys) | Reuses [aws-sts-and-profiles](../terraform/aws-sts-and-profiles/README.md) |
| 13 | Serverless: Lambda / Cloud Run functions / Azure Functions via Terraform | Free grants |
| 14 | Kubernetes intro: local `kind` cluster, then read (not run) EKS/GKE/AKS Terraform | Managed K8s **is not free**: only spin up for 1 hour on credits if you choose |
| 15 | Mini project: same small web stack on all three from one repo, cost review, destroy | Destroy everything |

Later (Day 16+): DR/backup, data residency (India regions, DPDP Act), hybrid/branch connectivity, cost tooling, Helm.

## Rules for every lab

1. Check the budget alert email is set up (Day 0) before creating anything.
2. Tag/label everything: `project=techudaan`, `owner=<name>`, `env=lab`.
3. End every lab with `terraform destroy`, then check the console for leftovers.
4. Never commit `*.tfstate`, `.terraform/`, keys, or service-account JSON.
5. If a step says **💸 may bill**, read it twice.
