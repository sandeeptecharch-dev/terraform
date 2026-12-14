# Terraform Day 2: Providers and Versions

> Goal: understand what a provider is, pin versions so the code works the same on every laptop and in Jenkins, use more than one region, and tag everything automatically.
>
> Prerequisite: [Day 1](../Day-1-Terraform-Workflow-And-Plan/README.md) done.
>
> 💰 Cost: **₹0**. Only empty S3 buckets. Destroy at the end of each step.

![Day 2: Providers and Versions at a glance](images/day-2-providers-and-versions.png)

---

## What you will do

| Step | Folder | You learn | Creates in AWS |
|------|--------|-----------|----------------|
| 01 | [`step-01-version-constraints-and-lock-file`](step-01-version-constraints-and-lock-file/) | `required_version`, `~>`, `.terraform.lock.hcl`, `init -upgrade` | nothing |
| 02 | [`step-02-two-regions-alias`](step-02-two-regions-alias/) | `alias`, `provider = aws.x`, v6 per-resource `region` | 3 S3 buckets in 3 regions |
| 03 | [`step-03-default-tags`](step-03-default-tags/) | `default_tags`, `tags` vs `tags_all` | 2 S3 buckets |
| 04 | [`step-04-second-provider-random`](step-04-second-provider-random/) | Two providers in one project | 1 S3 bucket |

---

## 1. What it is

A **provider** is a plugin that translates your `.tf` code into API calls for one platform.

```mermaid
flowchart LR
    TF[Terraform CLI<br/>terraform.exe] -->|gRPC| P[AWS provider<br/>plugin]
    P -->|HTTPS API calls| AWS[(AWS)]
    TF --> R[random provider] --> X[(no cloud,<br/>just values)]
```

| Word | Meaning |
|------|---------|
| `required_providers` | Which plugins this project needs and which versions are allowed |
| `source` | Where to download it: `hashicorp/aws` = `registry.terraform.io/hashicorp/aws` |
| `provider "aws" {}` | Settings for the plugin: region, profile, default tags |
| `alias` | A second copy of the same provider with other settings (another region or account) |
| `.terraform/` | Downloaded plugins (big, never commit) |
| `.terraform.lock.hcl` | Exact versions + checksums picked by `init` (small, **always commit**) |

**Two different versions** to control:

| What | Where | Example |
|------|-------|---------|
| Terraform CLI | `required_version` | `">= 1.6.0, < 2.0.0"` |
| Each provider | `required_providers { aws = { version = ... } }` | `"~> 6.0"` |

### Version constraint cheat sheet

| Constraint | Allows | Use when |
|------------|--------|----------|
| `= 6.10.0` | exactly 6.10.0 | Rare, very strict |
| `>= 6.0` | 6.0 and anything newer, **including 7.0** | Risky: majors break things |
| `~> 6.0` | 6.0 to 6.x (not 7.0) | **Most common** for providers |
| `~> 6.10.0` | 6.10.x patches only | Very cautious teams |
| `>= 6.0, < 6.20` | a range | Avoiding a known bad release |

`~>` = "pessimistic": only the **last** number given may grow.

## 2. Why it matters

- AWS provider releases every week. Major versions (5 → 6) rename and remove things. Without pins, code that worked yesterday breaks today.
- The lock file makes you, your teammate and Jenkins all use the **same** provider build.
- Real companies run in several regions (DR, data residency, CloudFront certificates in `us-east-1`), often in several accounts. `alias` handles both.
- `default_tags` gives every resource the cost/owner tags that finance asks for, without anyone forgetting.

## 3. Real enterprise example

A Mumbai e-commerce company keeps its app in `ap-south-1` (Indian customer data stays in India) and a DR copy of backups in `ap-southeast-1`. Its CloudFront certificate must be in `us-east-1`. One Terraform project uses one default provider plus aliases. Every resource gets `CostCenter`, `Owner` and `Environment` from `default_tags`, and a monthly AWS cost report groups spend by those tags. Provider version bumps go through a PR: someone runs `terraform init -upgrade`, the new `.terraform.lock.hcl` is reviewed, and Jenkins uses exactly that version.

---

## Step 01: Version constraints and the lock file (creates nothing)

```bash
cd step-01-version-constraints-and-lock-file
terraform version            # your CLI version
terraform init
```

Look at what `init` did:
```bash
ls -a                         # .terraform/ (plugins) and .terraform.lock.hcl
cat .terraform.lock.hcl
terraform providers          # tree of providers the code needs
terraform version            # now also shows provider registry.terraform.io/hashicorp/aws v6.x.y
```

The lock file looks like this:
```hcl
provider "registry.terraform.io/hashicorp/aws" {
  version     = "6.xx.0"
  constraints = "~> 6.0"
  hashes = [
    "h1:....",
    "zh:....",
  ]
}
```

**Experiment 1: the lock file wins.** Run `terraform init` again: it does **not** download a newer 6.x even if one exists. The lock file keeps it fixed.

**Experiment 2: change the constraint.** Edit `providers.tf` → `version = "~> 5.0"`, then:
```bash
terraform init
# Error: Failed to query available provider packages ...
# locked provider registry.terraform.io/hashicorp/aws 6.x.y does not match configured version constraint ~> 5.0
terraform init -upgrade      # allowed to pick a new version: moves to latest 5.x
cat .terraform.lock.hcl      # version changed
```
Put it back to `~> 6.0` and run `terraform init -upgrade` again.

**Experiment 3: CLI version guard.** Change `required_version = ">= 9.0.0"` and run `terraform plan`:
```text
Error: Unsupported Terraform Core version
```
Put it back.

**Experiment 4: team on Windows + Linux + Jenkins.** The lock file only has hashes for *your* OS. Add the others so your teammate's `init` doesn't fail:
```bash
terraform providers lock -platform=windows_amd64 -platform=linux_amd64 -platform=darwin_arm64
```

```bash
terraform apply      # prints your account id, creates nothing
```

---

## Step 02: Two regions with `alias` (and the v6 shortcut)

```bash
cd ../step-02-two-regions-alias
terraform init
terraform plan
```

In the plan, see which region each bucket goes to:

| Resource | How region is chosen | Region |
|----------|---------------------|--------|
| `aws_s3_bucket.mumbai` | default provider | ap-south-1 |
| `aws_s3_bucket.virginia` | `provider = aws.virginia` | us-east-1 |
| `aws_s3_bucket.singapore` | `region = "ap-southeast-1"` on the resource (AWS provider 6.x feature) | ap-southeast-1 |

```bash
terraform apply
aws s3api get-bucket-location --bucket <virginia-bucket-name> --profile terraform
# us-east-1 shows as "LocationConstraint": null  (AWS quirk)
```

**Which one to use?**
- Different **region**, same account: the v6 `region` argument is simplest.
- Different **account** or different **credentials/role**: you still need `alias` (each alias can have its own `profile` or `assume_role`).
- Modules (Day 6) receive aliases through `providers = { aws = aws.virginia }`.

```bash
terraform destroy
```

---

## Step 03: `default_tags`

```bash
cd ../step-03-default-tags
terraform init
terraform plan
```

In the plan, compare `tags` (what you wrote on the resource) and `tags_all` (defaults + yours):
```text
  + resource "aws_s3_bucket" "custom" {
      + tags     = {
          + "Environment" = "dev"
          + "Name"        = "custom-bucket"
        }
      + tags_all = {
          + "Environment" = "dev"          # resource value wins over default "lab"
          + "ManagedBy"   = "terraform"
          + "Name"        = "custom-bucket"
          + "Owner"       = "sandeep"
          + "Project"     = "techudaan"
        }
```

```bash
terraform apply
terraform output
terraform plan -var="owner=priya"    # ~ update on BOTH buckets: one line changed every resource
terraform destroy
```

---

## Step 04: A second provider (`random`)

```bash
cd ../step-04-second-provider-random
terraform init        # downloads TWO providers: aws and random
terraform providers
terraform apply
terraform output bucket_name     # e.g. tfday2-brave-tiger
terraform apply                  # no changes: random values are stored in state, not re-rolled
terraform destroy
```

> The `random` provider never calls an API. The value is made once, saved in state, and stays the same until the resource is replaced.

---

## Common mistakes

| Mistake | What happens | Fix |
|---------|--------------|-----|
| No `version` on a provider | Next major release breaks your code one morning | Always `~> X.0` |
| `>= 6.0` instead of `~> 6.0` | Silently upgrades to 7.0 | Use `~>` |
| Putting `.terraform.lock.hcl` in `.gitignore` | Laptop and Jenkins run different provider versions | **Commit** it |
| Committing `.terraform/` | Hundreds of MB in Git | It's in `.gitignore` |
| Forgetting `provider = aws.virginia` | Resource quietly lands in the default region | Check the region in the plan |
| `provider = "aws.virginia"` (with quotes) | Error | No quotes: `provider = aws.virginia` |
| Changing constraint but running plain `init` | "does not match configured version constraint" | `terraform init -upgrade` |
| Same tag in `default_tags` and `tags` with same value | Perpetual diff in older providers | Keep a key in only one place unless overriding |

---

## The command cheat sheet

```bash
terraform version                     # CLI + provider versions
terraform providers                   # which providers the code needs
terraform init                        # install versions from the lock file
terraform init -upgrade               # pick newest versions allowed by constraints, rewrite lock file
terraform providers lock -platform=windows_amd64 -platform=linux_amd64 -platform=darwin_arm64
```

---

## Interview questions for Day 2

<details><summary><b>1. What is a Terraform provider?</b></summary>

A plugin that knows one platform's API. Terraform core builds the plan; the provider makes the actual create/read/update/delete calls. Downloaded by `terraform init` from the Registry.
</details>

<details><summary><b>2. What does ~> 6.0 mean, and how is it different from >= 6.0?</b></summary>

`~> 6.0` allows 6.0 up to (not including) 7.0. `>= 6.0` also allows 7.0 and beyond, which may contain breaking changes.
</details>

<details><summary><b>3. What is .terraform.lock.hcl and should it be committed?</b></summary>

It records the exact provider versions and checksums chosen by `init`. Yes, commit it so every machine and pipeline uses the same build. Update it on purpose with `terraform init -upgrade`.
</details>

<details><summary><b>4. Difference between required_version and the provider version?</b></summary>

`required_version` limits the Terraform CLI version. `required_providers.<name>.version` limits each provider plugin.
</details>

<details><summary><b>5. How do you deploy to two regions or two accounts in one project?</b></summary>

Declare a second `provider "aws"` block with an `alias` (and its own region, profile or `assume_role`), then set `provider = aws.<alias>` on resources. In AWS provider 6.x, same-account multi-region can also use the per-resource `region` argument.
</details>

<details><summary><b>6. What are default_tags? What is tags_all?</b></summary>

`default_tags` in the provider block adds tags to every resource. `tags_all` is the computed merge of default tags and the resource's own `tags`; resource tags win on the same key.
</details>

<details><summary><b>7. Your teammate on Windows gets a checksum error on init but you don't. Why?</b></summary>

The lock file only has hashes for the platform where it was created. Fix: `terraform providers lock -platform=windows_amd64 -platform=linux_amd64 ...` and commit.
</details>

<details><summary><b>8. How do you upgrade the AWS provider safely in a team?</b></summary>

Branch → change the constraint if needed → `terraform init -upgrade` → `terraform plan` in each environment and check for unexpected changes → read the provider's upgrade guide for major versions → PR with the new lock file → pipeline applies.
</details>

---

## Day 2 checklist

- [ ] Step 01: read `.terraform.lock.hcl`, broke and fixed the constraint with `init -upgrade`, saw the CLI version error
- [ ] Step 01: added Windows + Linux hashes with `providers lock`
- [ ] Step 02: created buckets in 3 regions, using `alias` and the v6 `region` argument
- [ ] Step 03: saw `tags` vs `tags_all`, changed one variable and every resource got the new tag
- [ ] Step 04: used two providers in one project
- [ ] Destroyed everything (`aws s3 ls --profile terraform | grep tfday2` prints nothing)
- [ ] `.terraform.lock.hcl` committed, `.terraform/` not committed

---

## Push Day 2 to Git

```bash
cd <your terraform repo>                       # folder that has Day-0-Writing-Terraform-Code
# unzip Day-2-Providers-And-Versions.zip here
git status                                     # .terraform/ and *.tfstate must NOT be listed
git add Day-2-Providers-And-Versions
git commit -m "Day 2: Terraform providers and versions (constraints, lock file, alias, default_tags)"
git push origin main
```

After you run the steps, also commit each step's `.terraform.lock.hcl`:
```bash
git add Day-2-Providers-And-Versions/*/.terraform.lock.hcl
git commit -m "Day 2: add provider lock files"
git push
```

---

← [Day 1: Workflow and Plan Output](../Day-1-Terraform-Workflow-And-Plan/README.md) · Next: Day 3: State Basics and Drift *(coming next)*
