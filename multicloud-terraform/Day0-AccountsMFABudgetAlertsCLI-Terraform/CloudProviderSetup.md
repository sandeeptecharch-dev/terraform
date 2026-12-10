# Day 0: Accounts, MFA, Budget Alerts, CLIs and Terraform (AWS + GCP + Azure)

> Goal: by the end of today you can log in to all three clouds from your laptop, you get an email if anything ever starts costing money, and Terraform can say "who am I" on each cloud. **Nothing created today costs money.**
> Time: 2 to 3 hours. Each team member does this on their own accounts (free credits are per person, and nobody shares a root password).

---

## 1. What it is

Every cloud needs the same four things before you write any code:

| Step | AWS | GCP | Azure |
|------|-----|-----|-------|
| A. Account | AWS account (root user = your email) | Google account + Billing account + **Project** | Microsoft account + **Subscription** |
| B. Protect it | MFA on root, then a separate everyday user | 2-Step Verification on the Google account | MFA on the Microsoft/Entra account |
| C. Money guard | AWS Budgets ("Zero spend" budget) | Billing budget + alerts | Cost Management budget + spending limit |
| D. Tools | `aws` CLI | `gcloud` CLI | `az` CLI |
| E. Terraform login | CLI profile (access key) | Application Default Credentials | `az login` + `ARM_SUBSCRIPTION_ID` |

## 2. Why it matters

- **A stolen cloud login is the #1 way students get huge bills** (crypto-mining on someone else's card). MFA stops most of it.
- **Budget alerts are your smoke detector.** Free trials protect you, but alerts tell you *early* that something is running.
- Terraform does not log in by itself. It borrows the login of the CLI (or env vars). If the CLI works, Terraform works.

## 3. Real enterprise example

A Bengaluru fintech gives every engineer a sandbox: one AWS account, one GCP project and one Azure subscription, each with a ₹2,000 budget alert that emails the engineer and the platform team at 50%, 90% and 100%. Root/owner logins are locked in a password manager with hardware MFA; nobody uses them day to day. Terraform runs with a separate identity. Today you are building a tiny version of the same thing.

---

## 4. Before you start

- A **debit/credit card that works for international online payments** (all three do a small verification charge, ₹2 to ₹100, then refund it). RuPay may fail on some; Visa/Mastercard works best.
- A phone with an authenticator app: Google Authenticator, Microsoft Authenticator or Authy.
- A password manager (Bitwarden free is fine).
- Use a separate email alias per person, e.g. `yourname+aws@gmail.com`, so alerts are easy to filter.

---

## 5. AWS

### A1. Create the account
1. Go to https://aws.amazon.com/free and click **Create a free account**.
2. Choose the **Free plan** (not Paid). Free plan = up to $200 credits, 6 months, and AWS suspends instead of billing when it ends.
3. Support plan: **Basic (free)**.

### A2. MFA on root, then stop using root
1. Console → top right account name → **Security credentials** → **Assign MFA device** → Authenticator app.
2. Create your everyday identity. Follow [existing Day 0 section 11, steps 3 and 4](../../terraform/day-0-introduction-and-setup.md#11-setup-aws-cli-and-an-iam-user-for-terraform) to create an IAM user called `terraform` and a CLI profile called `terraform`. Enable MFA on that IAM user too if you give it console access.

### A3. Budget alert (₹0 guard)
1. Console → **Billing and Cost Management** → **Budgets** → **Create budget** → template **Zero spend budget** → your email → Create.
2. Billing → **Billing preferences** → turn on **Free Tier usage alerts** (emails at 85% of any free limit).
3. Set **Default region** in the console to **Asia Pacific (Mumbai) ap-south-1**.

### A4. Install and log in the CLI
Install AWS CLI v2: see [existing Day 0 section 11, step 2](../../terraform/day-0-introduction-and-setup.md#step-2-install-aws-cli-v2).
```bash
aws configure --profile terraform     # paste access key, region ap-south-1, output json
aws sts get-caller-identity --profile terraform
aws budgets describe-budgets --profile terraform \
  --account-id $(aws sts get-caller-identity --profile terraform --query Account --output text) \
  --query 'Budgets[].BudgetName'
```
✅ You should see your account id and the budget name.

---

## 6. GCP

### B1. Create the account and project
1. Use a Google account with **2-Step Verification** on (https://myaccount.google.com/security).
2. Go to https://cloud.google.com/free → **Get started for free** → country **India** → add card. You get **$300 for 90 days**. GCP will **not** bill you unless you click "Activate full account / Upgrade". Don't click it.
3. Console → project picker → **New project** → name `techudaan-lab`. GCP adds a suffix to make the **project ID** unique, e.g. `techudaan-lab-482913`. Write the ID down; you will use it everywhere.

### B2. Budget alert
Console → **Billing** → **Budgets & alerts** → **Create budget**:
- Scope: all projects. Amount: **₹100** (or the smallest your currency allows).
- Thresholds: **1%, 50%, 100%** (actual). Email billing admins: on.

Or by CLI after step B3:
```bash
gcloud billing accounts list                     # copy ACCOUNT_ID like 01ABCD-23EFGH-45IJKL
gcloud services enable billingbudgets.googleapis.com
gcloud billing budgets create --billing-account=ACCOUNT_ID \
  --display-name="techudaan-zero" --budget-amount=100INR \
  --threshold-rule=percent=0.01 --threshold-rule=percent=0.5 --threshold-rule=percent=1.0
```

### B3. Install and log in the CLI
```bash
# Windows:  winget install Google.CloudSDK
# macOS:    brew install --cask google-cloud-sdk
# Ubuntu/WSL:
sudo apt-get install -y apt-transport-https ca-certificates gnupg curl
curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list
sudo apt-get update && sudo apt-get install -y google-cloud-cli

gcloud init                                   # log in, pick techudaan-lab-xxxxx
gcloud config set compute/region asia-south1
gcloud auth application-default login         # the login Terraform uses (ADC)
gcloud config list
```
✅ You should see your email, project ID and region.

> Note: GCP's *Always Free* VM and bucket only exist in `us-central1`, `us-west1`, `us-east1`. For labs we use credits in Mumbai; on Day 6 we pick `us-central1` for the VM so it stays free even after credits.

---

## 7. Azure

### C1. Create the account
1. Go to https://azure.microsoft.com/free → **Try Azure for free** → sign in (or create) a Microsoft account → phone + card verification.
2. You get **$200 credit for 30 days** + 12 months of selected free services. A **spending limit** is on by default: Azure disables resources instead of billing you. **Never click "Remove spending limit" / "Upgrade".**
3. Student with college email? Use **Azure for Students** instead ($100, no card).

### C2. MFA
https://mysignins.microsoft.com/security-info → add **Microsoft Authenticator**. (New Azure tenants also enforce MFA for portal/CLI sign-in.)

### C3. Budget alert
Portal → **Cost Management + Billing** → **Cost Management** → **Budgets** → **Add**:
- Scope: your subscription. Reset: Monthly. Amount: **₹100**.
- Alert conditions: Actual 1%, 50%, 100% → your email.

### C4. Install and log in the CLI
```bash
# Windows:    winget install -e --id Microsoft.AzureCLI
# macOS:      brew install azure-cli
# Ubuntu/WSL: curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

az login                                     # browser opens; pick your subscription
az account show --query "{name:name, id:id, state:state}" -o table
az consumption budget list -o table          # shows the budget from C3
az config set defaults.location=centralindia

# Terraform's azurerm v4 provider needs the subscription id:
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)      # bash/zsh
# PowerShell: $env:ARM_SUBSCRIPTION_ID = az account show --query id -o tsv
```
✅ State should be `Enabled`.

---

## 8. Terraform (once, for all three)

Install: see [existing Day 0 section 10](../../terraform/day-0-introduction-and-setup.md#10-setup-install-terraform). Then:
```bash
terraform -version        # 1.6 or newer
```
Editor: VS Code + **HashiCorp Terraform** extension.

---

## 9. Verify: "who am I" on all three with Terraform (₹0)

The [verify/](verify/) folder has three tiny configs that only **read** your identity using data sources. They create nothing.

```bash
cd verify/aws
terraform init && terraform apply          # type yes; prints account id + ARN

cd ../gcp
terraform init && terraform apply -var="project_id=techudaan-lab-xxxxx"

cd ../azure
terraform init && terraform apply          # needs ARM_SUBSCRIPTION_ID set
```
Since nothing is created, there is nothing to destroy. If all three print outputs, Day 0 is done.

---

## 10. Common mistakes

| Mistake | What happens | Fix |
|---------|-------------|-----|
| Using AWS root user for daily work | One leaked password = full control of your card | MFA on root, use the `terraform` IAM user |
| Choosing AWS "Paid plan" or clicking GCP "Upgrade" / Azure "Remove spending limit" | Free-trial protection is gone, real billing starts | Stay on free plan; ask before upgrading anything |
| Committing access keys or service-account JSON to GitHub | Bots find them in minutes | `.gitignore` (in this folder), never paste keys in code |
| Forgetting `gcloud auth application-default login` | Terraform GCP error: "could not find default credentials" | Run it once |
| Not setting `ARM_SUBSCRIPTION_ID` | azurerm v4 error: "subscription ID could not be determined" | `export ARM_SUBSCRIPTION_ID=...` |
| Wrong GCP project | Resources land in an unexpected project | `gcloud config list` before every lab |
| Budget alert to an email nobody reads | You find out at month end | Use the email you check daily |
| Creating Azure and then pausing for a month | The 30-day credit expires unused | Keep pace: finish Days 1 to 15 within 30 days |

---

## 11. Day 0 checklist

- [ ] AWS: account (Free plan), root MFA, `terraform` IAM user, zero-spend budget, Free Tier alerts
- [ ] GCP: trial active, 2-Step Verification, project created, budget ₹100 with alerts, `gcloud` + ADC login
- [ ] Azure: free account, MFA, budget ₹100 with alerts, `az login`, `ARM_SUBSCRIPTION_ID` set
- [ ] Terraform installed; `verify/aws`, `verify/gcp`, `verify/azure` all print outputs
- [ ] Project IDs / account IDs saved in your password manager notes

Next: **Day 1 — Cloud basics** (regions, zones, account vs project vs subscription, IAM mental model).
