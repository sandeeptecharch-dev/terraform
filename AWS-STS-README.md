# AWS STS and CLI Profiles (for Terraform)

> Side topic for **Terraform Day 0** setup. Explains what AWS STS is, how AWS CLI profiles work, how to switch between **dev / staging / prod**, and how Terraform uses all of this. Every concept has a file you can run.

---

## Folder layout

```text
aws-sts-and-profiles/
├── README.md                          # this explanation + labs + interview Q&A
├── aws/
│   ├── config.example                 # sample ~/.aws/config with dev/staging/prod profiles
│   └── credentials.example            # sample ~/.aws/credentials (fake keys)
├── iam/
│   ├── trust-policy.json              # who can assume a role
│   ├── trust-policy-prod-mfa.json     # same, but MFA required (prod)
│   ├── user-allow-assume-roles.json   # user-side permission to call sts:AssumeRole
│   └── github-oidc-trust-policy.json  # let GitHub Actions assume a role (no keys)
├── bootstrap-roles/
│   └── main.tf                        # Terraform that creates the 3 practice roles
├── terraform-multi-env/
│   ├── providers.tf                   # provider with assume_role per environment
│   ├── variables.tf
│   ├── main.tf                        # caller identity + one S3 bucket
│   ├── outputs.tf                     # prints "who am I"
│   └── envs/dev.tfvars, staging.tfvars, prod.tfvars
├── scripts/
│   ├── assume-role.sh                 # get temp creds by hand (supports MFA)
│   ├── clear-creds.sh                 # go back to normal
│   └── whoami-all.sh                  # show identity of every profile
└── github-actions/
    └── terraform-plan-oidc.yml        # CI example: STS via OIDC, then terraform plan
```

> Replace `111122223333` with **your** 12-digit account ID everywhere.

---

## 1. What is AWS STS?

**STS = Security Token Service.** It is the AWS service that hands out **temporary credentials**.

| Long-term credentials (IAM user keys) | Temporary credentials (from STS) |
|---------------------------------------|----------------------------------|
| `AKIA...` access key + secret | `ASIA...` access key + secret + **session token** |
| Valid until you delete/rotate them | Expire automatically (15 min to 12 h) |
| If leaked, dangerous for a long time | If leaked, useless after expiry |
| Stored in `~/.aws/credentials` | Created on demand, usually not stored |

> **Simple analogy:** Your IAM user is your **employee ID card**. STS is the **reception desk** that gives you a **visitor badge** for a specific floor (role) that stops working at 6 PM.

### Main STS API calls

| API | What it does | Where you see it |
|-----|--------------|------------------|
| `GetCallerIdentity` | "Who am I right now?" Returns account, user/role ARN. Needs no permissions. | `aws sts get-caller-identity` |
| `AssumeRole` | Become a role and get temp creds | CLI profiles with `role_arn`, Terraform `assume_role {}` |
| `AssumeRoleWithWebIdentity` | Same, but proven with an OIDC token (GitHub Actions, EKS pods) | CI/CD, IRSA in Kubernetes |
| `AssumeRoleWithSAML` | Same, but proven with a company SSO login | Corporate SSO |
| `GetSessionToken` | Temp creds for **yourself**, usually to add MFA | MFA-protected CLI work |

```mermaid
sequenceDiagram
    participant You as You (terraform-user keys)
    participant STS as AWS STS
    participant AWS as AWS service (S3, EC2...)
    You->>STS: AssumeRole(TerraformDevRole)
    STS-->>STS: Check trust policy + your permission
    STS-->>You: Temp keys (ASIA...) + session token, 1 hour
    You->>AWS: Create bucket using temp keys
    AWS-->>You: OK (acting as TerraformDevRole)
```

---

## 2. What is an AWS CLI profile?

A **profile** is a named set of settings (credentials + region) so you can switch identities without retyping keys.

```bash
aws configure --profile sandy        # creates/updates profile "sandy"
aws configure list-profiles          # default, sandy, terraform
aws configure list --profile sandy   # where each value comes from
```

Two files store them:

| File | Holds | Section header |
|------|-------|----------------|
| `~/.aws/credentials` | access keys | `[sandy]` |
| `~/.aws/config` | region, output, roles, MFA | `[profile sandy]` (note the word `profile`) except `[default]` |

See [`aws/config.example`](aws/config.example) and [`aws/credentials.example`](aws/credentials.example).

### Why `aws sts get-caller-identity --profile dev` fails

If `list-profiles` shows only `default`, `sandy`, `terraform`, then `dev` does not exist yet:

```text
The config profile (dev) could not be found
```

Fix: add a `[profile dev]` section to `~/.aws/config` (section 4 below).

### How the CLI chooses a profile

1. `--profile dev` on the command
2. `AWS_PROFILE=dev` environment variable
3. `default`

> If `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` env vars are set, they **win over** the profile. This is a classic "why am I the wrong user?" bug. Check with `env | grep AWS_`.

---

## 3. Roles: trust policy vs permission policy

An **IAM role** is an identity with **no password and no keys**. You can only *become* it through STS.

Every role has two policies. Interviewers always ask this:

| Policy | Question it answers | Example file |
|--------|---------------------|--------------|
| **Trust policy** | **WHO** may assume this role? | [`iam/trust-policy.json`](iam/trust-policy.json) |
| **Permission policy** | **WHAT** can the role do once assumed? | `PowerUserAccess`, `AmazonS3FullAccess` |

And the **caller** also needs permission to call `sts:AssumeRole` on that role: [`iam/user-allow-assume-roles.json`](iam/user-allow-assume-roles.json). (If your user has `AdministratorAccess`, it already has this.)

Production gets an extra condition: **MFA must be present** ([`iam/trust-policy-prod-mfa.json`](iam/trust-policy-prod-mfa.json)):

```json
"Condition": { "Bool": { "aws:MultiFactorAuthPresent": "true" } }
```

---

## 4. The dev / staging / prod setup

**Real companies:** one AWS account per environment (often with AWS Organizations). You log in once, then assume a role in each account.
**Your practice:** one account, three roles. Same idea, same commands.

```mermaid
flowchart LR
    U["IAM user: terraform-user<br/>(long-term keys, profile 'terraform')"]
    U -- "sts:AssumeRole" --> D["TerraformDevRole<br/>profile 'dev'"]
    U -- "sts:AssumeRole" --> S["TerraformStagingRole<br/>profile 'staging'"]
    U -- "sts:AssumeRole + MFA" --> P["TerraformProdRole<br/>profile 'prod'"]
    D --> R1[(dev resources)]
    S --> R2[(staging resources)]
    P --> R3[(prod resources)]
```

`~/.aws/config` (full version in [`aws/config.example`](aws/config.example)):

```ini
[profile dev]
role_arn       = arn:aws:iam::111122223333:role/TerraformDevRole
source_profile = terraform
region         = ap-south-1

[profile prod]
role_arn       = arn:aws:iam::111122223333:role/TerraformProdRole
source_profile = terraform
mfa_serial     = arn:aws:iam::111122223333:mfa/terraform-user
region         = ap-south-1
```

- `source_profile` = whose keys are used to **ask** STS.
- `role_arn` = which role you **become**.
- `mfa_serial` = CLI will prompt `Enter MFA code`.
- The CLI **caches** the temp creds in `~/.aws/cli/cache/` until they expire.

Switch environments:

```bash
aws s3 ls --profile dev          # one command
export AWS_PROFILE=staging        # whole terminal session (Linux/macOS)
$env:AWS_PROFILE = "staging"      # PowerShell
aws sts get-caller-identity       # confirm!
unset AWS_PROFILE
```

---

## 5. How Terraform uses STS

Three common ways, from simplest to most "enterprise":

| # | Method | Where | Used for |
|---|--------|-------|----------|
| A | `profile = "dev"` in provider (or `AWS_PROFILE=dev`) | your laptop | quick practice |
| B | `profile = "terraform"` + `assume_role { role_arn = ... }` in provider | laptop or CI | **one codebase, many environments** (this folder) |
| C | OIDC in CI: GitHub gets a token, STS swaps it for temp creds | GitHub Actions / GitLab | **no access keys stored anywhere** (best practice) |

Method B, from [`terraform-multi-env/providers.tf`](terraform-multi-env/providers.tf):

```hcl
provider "aws" {
  region  = var.region
  profile = var.base_profile == "" ? null : var.base_profile

  dynamic "assume_role" {
    for_each = var.role_arn == "" ? [] : [var.role_arn]
    content {
      role_arn     = assume_role.value
      session_name = "terraform-${var.environment}"
    }
  }
}
```

The `dynamic` block just means "only add `assume_role` when a role ARN is given". In CI we pass `role_arn=""` because OIDC already gave us a role.

> ⚠️ Terraform **cannot prompt for an MFA code**. For a prod role with MFA, first get a session with [`scripts/assume-role.sh`](scripts/assume-role.sh) (exports temp keys), then run Terraform with `role_arn=""`.

---

## 6. Hands-on labs

Prerequisite: profile `terraform` works (`aws sts get-caller-identity --profile terraform`). Install `jq` for the scripts.

### Lab 1: Who am I?

```bash
aws sts get-caller-identity --profile terraform
aws sts get-caller-identity --profile sandy
aws sts get-caller-identity --profile dev        # fails: profile not found (expected)
bash scripts/whoami-all.sh
```

**Look for:** the `Arn` field. `:user/...` means IAM user, `:assumed-role/...` means STS role session.

### Lab 2: Create the 3 roles with Terraform

```bash
cd bootstrap-roles
terraform init
terraform plan      # + 3 aws_iam_role, + 3 aws_iam_role_policy_attachment
terraform apply
terraform output role_arns
```

### Lab 3: Add the profiles and switch

1. Copy the `[profile dev]`, `[profile staging]`, `[profile prod]` blocks from `aws/config.example` into `~/.aws/config`, with your account ID.
2. Run:

```bash
aws configure list-profiles
aws sts get-caller-identity --profile dev
# "Arn": "arn:aws:iam::<acct>:assumed-role/TerraformDevRole/my-dev"
ls ~/.aws/cli/cache/                         # cached temp creds
aws sts get-caller-identity --profile prod   # asks for MFA code
```

No MFA device yet? IAM → Users → terraform-user → Security credentials → Assign MFA device (authenticator app). The `mfa_serial` is shown there.

### Lab 4: Do it by hand (to really understand)

```bash
aws sts assume-role \
  --role-arn arn:aws:iam::111122223333:role/TerraformDevRole \
  --role-session-name manual-test \
  --profile terraform
```

Look at the output: `AccessKeyId` starts with **ASIA**, there is a `SessionToken`, and an `Expiration`. Now use the script:

```bash
source scripts/assume-role.sh dev
aws s3 ls                    # running as TerraformDevRole
env | grep AWS_              # the 3 temporary variables
source scripts/clear-creds.sh
```

### Lab 5: One Terraform codebase, three environments

```bash
cd terraform-multi-env
# put your account ID into envs/*.tfvars first
terraform init

terraform workspace new dev
terraform apply -var-file=envs/dev.tfvars
terraform output who_am_i        # assumed-role/TerraformDevRole/terraform-dev

terraform workspace new staging
terraform apply -var-file=envs/staging.tfvars
terraform output who_am_i        # assumed-role/TerraformStagingRole/terraform-staging

# clean up both
terraform destroy -var-file=envs/staging.tfvars
terraform workspace select dev
terraform destroy -var-file=envs/dev.tfvars
```

Workspaces keep a **separate state per environment** (covered properly on the Workspaces day).

### Lab 6: Prod with MFA

```bash
source scripts/assume-role.sh prod 123456     # your current 6-digit code
cd terraform-multi-env
terraform workspace new prod
terraform plan -var-file=envs/prod.tfvars -var="base_profile=" -var="role_arn="
source scripts/clear-creds.sh
```

### Lab 7 (optional): GitHub Actions with OIDC

Follow the header of [`github-actions/terraform-plan-oidc.yml`](github-actions/terraform-plan-oidc.yml). Copy it to `.github/workflows/` at the repo root. The pipeline runs `aws sts get-caller-identity` and `terraform plan` **without any access key saved in GitHub**.

```mermaid
sequenceDiagram
    participant GH as GitHub Actions
    participant OIDC as GitHub OIDC provider
    participant STS as AWS STS
    GH->>OIDC: Request ID token (id-token: write)
    OIDC-->>GH: Signed JWT (repo, branch)
    GH->>STS: AssumeRoleWithWebIdentity(role, JWT)
    STS-->>STS: Check trust policy (aud + sub = your repo)
    STS-->>GH: Temp creds
    GH->>GH: terraform plan
```

### Cleanup

```bash
cd terraform-multi-env && terraform destroy -var-file=envs/dev.tfvars   # per workspace
cd ../bootstrap-roles && terraform destroy
```

---

## 7. Common errors

| Error | Meaning | Fix |
|-------|---------|-----|
| `The config profile (dev) could not be found` | No `[profile dev]` in `~/.aws/config` | Add it (Lab 3) |
| `AccessDenied ... is not authorized to perform: sts:AssumeRole` | Trust policy does not list you, or user lacks `sts:AssumeRole` | Check trust policy principal ARN + user policy |
| `ExpiredToken` | Temp creds expired | Re-run assume, or delete `~/.aws/cli/cache/*` |
| `InvalidClientTokenId` | Wrong/deleted access key | `aws configure --profile terraform` again |
| `MultiFactorAuthentication failed` | Wrong or reused MFA code | Wait for the next code |
| Terraform uses the wrong account | `AWS_ACCESS_KEY_ID` env vars override the profile | `source scripts/clear-creds.sh` |

---

## 8. Interview questions

<details><summary><b>1. What is AWS STS?</b></summary>

A global AWS service that issues temporary, limited-time credentials (access key, secret key, session token) via AssumeRole, AssumeRoleWithWebIdentity, AssumeRoleWithSAML and GetSessionToken.
</details>

<details><summary><b>2. Why temporary credentials instead of access keys?</b></summary>

They expire automatically, so a leak has a short blast radius. Nothing long-lived has to be stored or rotated, and every session is logged in CloudTrail with a session name.
</details>

<details><summary><b>3. What does <code>aws sts get-caller-identity</code> do?</b></summary>

Shows the account, user/role ARN and user ID of the credentials in use. It needs no IAM permission, so it is the first debugging command for "am I the right identity?".
</details>

<details><summary><b>4. Trust policy vs permission policy?</b></summary>

Trust policy (on the role) = who can assume it. Permission policy = what the role can do. Both must allow, and the caller also needs `sts:AssumeRole` permission.
</details>

<details><summary><b>5. How do you manage dev/staging/prod credentials with the AWS CLI?</b></summary>

One base profile with keys (or SSO), and one profile per environment with `role_arn` + `source_profile` (+ `mfa_serial` for prod). Switch with `--profile` or `AWS_PROFILE`.
</details>

<details><summary><b>6. How does Terraform deploy to multiple AWS accounts?</b></summary>

Using `assume_role` in the provider block (one role per account/environment), separate state per environment (workspaces or separate folders/backends), and provider aliases when one config must touch several accounts at once.
</details>

<details><summary><b>7. How do you run Terraform in CI without storing AWS keys?</b></summary>

OIDC federation. The CI system gets a signed token, and STS `AssumeRoleWithWebIdentity` swaps it for temporary credentials. The role's trust policy limits which repo or branch may assume it.
</details>

<details><summary><b>8. Temp keys start with what prefix?</b></summary>

`ASIA` (temporary, needs a session token). Long-term IAM user keys start with `AKIA`.
</details>

<details><summary><b>9. Max session duration of an assumed role?</b></summary>

1 hour by default, configurable up to 12 hours on the role (`max_session_duration`). Role chaining (a role assuming another role) is limited to 1 hour.
</details>

<details><summary><b>10. Credential precedence in the AWS CLI / SDK?</b></summary>

Command-line options, then environment variables, then the shared credentials/config files (profile), then container/instance role (ECS task role, EC2 instance profile).
</details>

---

## 9. Checklist

- [ ] I can explain STS and temporary credentials in one sentence
- [ ] I know the difference between `~/.aws/credentials` and `~/.aws/config`
- [ ] I can explain trust policy vs permission policy
- [ ] Created the 3 roles (Lab 2)
- [ ] `aws sts get-caller-identity --profile dev` shows `assumed-role`
- [ ] Assumed a role by hand and saw `ASIA...` + session token
- [ ] Ran the same Terraform code against dev and staging
- [ ] Used MFA for prod
- [ ] (Optional) Ran terraform plan from GitHub Actions with OIDC
- [ ] Destroyed everything

---

← Back to [Day 0: Introduction and Setup](../day-0-introduction-and-setup.md)
