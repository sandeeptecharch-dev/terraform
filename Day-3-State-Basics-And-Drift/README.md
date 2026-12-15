# Terraform Day 3: State Basics and Drift

![Day 3: State and Drift at a glance](images/day-3-state-basics-and-drift.png)

> Goal: understand the state file (Terraform's memory), use the `terraform state` commands safely, and catch and fix **drift**: changes someone made in the AWS console behind Terraform's back.
>
> Prerequisite: [Day 2](../Day-2-Providers-And-Versions/README.md) done.
>
> 💰 Cost: **₹0**. Only empty S3 buckets and security groups. Destroy at the end of each step.
>
> 🧰 Optional but handy: `jq` for reading JSON (`sudo apt install jq`, `brew install jq`, `winget install jqlang.jq`).

---

## What you will do

| Step | Folder | You learn | Creates in AWS |
|------|--------|-----------|----------------|
| 01 | [`step-01-inside-the-state-file`](step-01-inside-the-state-file/) | What's inside `terraform.tfstate`, `state list`, `state show`, what happens if state is lost | 1 bucket, 1 security group |
| 02 | [`step-02-move-remove-reimport`](step-02-move-remove-reimport/) | Renaming with `moved {}` / `state mv`, forgetting with `state rm`, re-adopting with `import` | 1 bucket |
| 03 | [`step-03-detect-and-fix-drift`](step-03-detect-and-fix-drift/) | Make drift by hand, find it with `plan -refresh-only`, fix it two ways | 1 bucket + versioning, 1 security group |

---

## 1. What it is

**State** is a JSON file (`terraform.tfstate`) where Terraform remembers **which real AWS object belongs to which block in your code**.

```mermaid
flowchart LR
    C["Code (.tf)<br/>what you WANT"] --> P{terraform plan}
    S["State (.tfstate)<br/>what Terraform THINKS exists"] --> P
    A["AWS<br/>what REALLY exists"] -->|refresh| P
    P --> D["Diff:<br/>+ ~ -/+ -"]
```

| Term | Meaning |
|------|---------|
| State | Map: `aws_s3_bucket.notes` ↔ bucket `tfday3-notes-2025...` + all its attributes |
| Refresh | During `plan`, Terraform reads the real objects from AWS and updates its picture |
| **Drift** | Real AWS no longer matches state, because someone changed it outside Terraform |
| `serial` | A counter that goes up every time state changes |
| `terraform.tfstate.backup` | The previous version, written on each apply |

## 2. Why it matters

- **Lose the state = Terraform forgets everything.** Next `apply` tries to create it all again (duplicates or name clashes), and `destroy` can't clean up.
- **State holds secrets** (database passwords, private keys) in plain text. Never commit it, never share it.
- **Drift is normal in real life:** someone opens port 22 in the console at 2 AM during an incident and forgets. The next `terraform apply` silently undoes it, or worse, someone's fix is lost. You must spot drift *before* applying.

## 3. Real enterprise example

A Gurugram SaaS company runs a scheduled Jenkins job every morning: `terraform plan -refresh-only -detailed-exitcode` on each environment. Exit code 2 = drift, and the job posts the diff to the team's Slack channel. Last month it caught a security group in prod with `0.0.0.0/0` on port 22, added by hand during a late-night debug. The team reverted it with a normal `apply` within the hour. Renames of resources during refactors are done with `moved {}` blocks in a PR, never by hand-editing state.

---

## Step 01: Inside the state file

```bash
cd step-01-inside-the-state-file
terraform init
terraform apply          # yes
ls                       # terraform.tfstate appeared
```

**Read it (read only!)**
```bash
cat terraform.tfstate | head -40
jq '.version, .serial, .terraform_version' terraform.tfstate
jq '.resources[] | {type, name, mode}' terraform.tfstate
```
You'll see both `managed` resources (bucket, SG) and the `data` source (default VPC).

**The safe way to read state: the CLI**
```bash
terraform state list                         # every address Terraform tracks
terraform state show aws_s3_bucket.notes     # all attributes of one resource
terraform show                               # whole state, human-readable
terraform state pull > state.json            # raw JSON (works with remote state too, Day 4)
```

**Watch the serial and the backup**
```bash
jq .serial terraform.tfstate                 # note the number
```
Edit `main.tf`: add `tags = { Owner = "sandeep" }` inside the bucket block. Then:
```bash
terraform apply                              # ~ update in-place
jq .serial terraform.tfstate                 # went up
ls terraform.tfstate*                        # .backup = the previous version
```

**What if state is lost? (plan only, safe)**
```bash
mv terraform.tfstate /tmp/day3-state-saved
terraform plan          # Plan: 2 to add. Terraform forgot it already built them!
mv /tmp/day3-state-saved terraform.tfstate
terraform plan          # No changes. Phew.
```
> Never run `apply` with lost state: you'd get a second bucket and SG, and the first ones become orphans nobody manages.

```bash
terraform destroy
```

---

## Step 02: Rename, forget, re-adopt

```bash
cd ../step-02-move-remove-reimport
terraform init
terraform apply
```

### 2a. Rename a resource without destroying it

Edit `main.tf`: change `"logs"` to `"app_logs"` in the resource **and** in the output (`aws_s3_bucket.app_logs.bucket`). Then:
```bash
terraform plan
# - aws_s3_bucket.logs will be destroyed
# + aws_s3_bucket.app_logs will be created      ← Terraform thinks it's a NEW bucket!
```
That would delete a bucket with data. Two ways to tell Terraform "it's the same thing, renamed":

**Modern way (recommended): `moved {}` block** — add to `main.tf`:
```hcl
moved {
  from = aws_s3_bucket.logs
  to   = aws_s3_bucket.app_logs
}
```
```bash
terraform plan     # aws_s3_bucket.logs has moved to aws_s3_bucket.app_logs ... 0 to add, 0 to destroy
terraform apply
```
It's in code, so it's reviewed in a PR and works for every teammate and pipeline.

**Old way (CLI):** instead of `moved {}` you could run
```bash
terraform state mv aws_s3_bucket.logs aws_s3_bucket.app_logs
```
Works, but only on your machine's state and leaves no record in Git.

### 2b. Forget a resource, then adopt it back

```bash
BUCKET=$(terraform output -raw bucket_name)
terraform state rm aws_s3_bucket.app_logs       # Terraform forgets it
aws s3 ls --profile terraform | grep tfday3-logs  # but it still exists in AWS!
terraform plan                                    # wants to CREATE a new one
```
Bring it back under management:
```bash
terraform import aws_s3_bucket.app_logs "$BUCKET"
terraform plan                                    # No changes
```
> `state rm` is used when you want Terraform to **stop managing** something without deleting it (e.g. handing it to another team's project). Day 5 covers `import {}` blocks in depth.

```bash
terraform destroy
```

---

## Step 03: Detect and fix drift

```bash
cd ../step-03-detect-and-fix-drift
terraform init
terraform apply
BUCKET=$(terraform output -raw bucket_name)
SG=$(terraform output -raw security_group_id)
```

### 3a. Make drift (pretend you're a colleague in the console)

```bash
# 1. Suspend versioning on the bucket
aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Suspended --profile terraform

# 2. Add a tag to the security group
aws ec2 create-tags --resources "$SG" --tags Key=Owner,Value=someone-else --profile terraform
```
(Or do the same by clicking in the AWS console.)

### 3b. Detect it

```bash
terraform plan -refresh-only
```
```text
Note: Objects have changed outside of Terraform

  # aws_s3_bucket_versioning.data has changed
  ~ versioning_configuration {
      ~ status = "Enabled" -> "Suspended"
  # aws_security_group.web has changed
  ~ tags = {
      ~ "Owner" = "sandeep" -> "someone-else"
```
`-refresh-only` shows **only** what changed in AWS. It never proposes changes to AWS.

For a pipeline:
```bash
terraform plan -refresh-only -detailed-exitcode; echo $?    # 2 = drift found
```

### 3c. Fix it: choose one

| Option | When | Command |
|--------|------|---------|
| **A. Revert AWS to match code** | The manual change was a mistake | `terraform apply` |
| **B. Keep the manual change** | The change was right (e.g. an emergency fix) | Update the `.tf` code to match, then `terraform apply` (shows no changes) |
| (B-shortcut) Accept into state only | Rare | `terraform apply -refresh-only` — **then you must still update the code**, or the next normal apply reverts it |

Try **A**:
```bash
terraform apply           # versioning back to Enabled, tag back to sandeep
terraform plan            # No changes
```

### 3d. The blind spot: things Terraform does NOT manage

```bash
aws ec2 authorize-security-group-ingress --group-id "$SG" \
  --protocol tcp --port 22 --cidr 0.0.0.0/0 --profile terraform
terraform plan -refresh-only      # No changes!
```
The SG resource here has no rules in code, and no `aws_vpc_security_group_ingress_rule` exists, so Terraform **doesn't track rules** at all. Drift detection only covers attributes Terraform manages. (Tools like AWS Config catch the rest.)

```bash
aws ec2 revoke-security-group-ingress --group-id "$SG" \
  --protocol tcp --port 22 --cidr 0.0.0.0/0 --profile terraform
terraform destroy
```

---

## Common mistakes

| Mistake | What happens | Fix |
|---------|--------------|-----|
| Committing `terraform.tfstate` | Secrets leak, teammates overwrite each other | `.gitignore`; use a remote backend (Day 4) |
| Editing the state JSON by hand | Corrupt state, Terraform loses track | Only `terraform state mv/rm`, `moved {}`, `import` |
| Renaming a resource in code only | Plan shows destroy + create, data lost | `moved {}` block |
| `state rm` and forgetting about it | Orphan resource still running (and billing) | Re-import or delete it in AWS |
| Running `apply` without noticing "Objects have changed outside of Terraform" | Someone's manual fix silently reverted | Read that section; run `plan -refresh-only` first |
| `apply -refresh-only` without updating code | Next `apply` reverts the change anyway | Always update code to match |
| Deleting `terraform.tfstate` to "start fresh" | Duplicates and orphans | `terraform destroy` first |

---

## The command cheat sheet

```bash
terraform state list                          # what Terraform tracks
terraform state show <address>                # one resource's attributes
terraform show                                # whole state, readable
terraform state pull > state.json             # raw state JSON
terraform state mv <old> <new>                # rename (prefer moved {} block)
terraform state rm <address>                  # forget, don't delete
terraform import <address> <id>               # adopt an existing object
terraform plan -refresh-only                  # show drift only
terraform apply -refresh-only                 # accept drift into state
terraform plan -refresh-only -detailed-exitcode   # 0 none, 2 drift
```

---

## Push Day 3 to Git

```bash
cd <your terraform repo>                       # folder that has Day-0-Writing-Terraform-Code
# unzip Day-3-State-Basics-And-Drift.zip here
git status                                     # terraform.tfstate*, state.json, .terraform/ must NOT be listed
git add Day-3-State-Basics-And-Drift
git commit -m "Day 3: Terraform state basics and drift (state commands, moved, import, refresh-only)"
git push origin main
```

---

## Interview questions for Day 3

<details><summary><b>1. What is Terraform state and why is it needed?</b></summary>

A JSON file mapping each resource address in code to a real object ID and its attributes. Terraform needs it to know what it already manages, to calculate diffs, to track dependencies for deletes, and for performance (no need to scan the whole account).
</details>

<details><summary><b>2. What happens if the state file is deleted?</b></summary>

Terraform forgets everything. The next plan shows every resource as new; applying creates duplicates or fails on name clashes, and the old resources become unmanaged orphans. Recover from the `.backup`, from versioned remote storage (S3 versioning), or re-import.
</details>

<details><summary><b>3. What is drift and how do you detect it?</b></summary>

Real infrastructure changed outside Terraform. Detect with `terraform plan -refresh-only` (or any plan, under "Objects have changed outside of Terraform"); automate with `-detailed-exitcode` in a scheduled pipeline.
</details>

<details><summary><b>4. How do you fix drift?</b></summary>

Either run `terraform apply` to revert AWS to the code, or update the code to match the manual change and apply. `apply -refresh-only` only updates state; code must still be updated.
</details>

<details><summary><b>5. terraform state rm vs terraform destroy -target?</b></summary>

`state rm` removes the resource from state only; it keeps running in AWS. `destroy -target` deletes the real resource.
</details>

<details><summary><b>6. How do you rename a resource without recreating it?</b></summary>

Add a `moved { from = ... to = ... }` block (Terraform 1.1+), or run `terraform state mv`. `moved` is preferred because it's in code and reviewed.
</details>

<details><summary><b>7. Why should state never be committed to Git?</b></summary>

It contains secrets in plain text, and two people working from Git copies will overwrite each other's state. Use a remote backend with locking and encryption (S3).
</details>

<details><summary><b>8. Does Terraform detect a security group rule added in the console?</b></summary>

Only if Terraform manages that part: inline `ingress` blocks or separate rule resources cover their own rules. An extra rule on an SG whose rules aren't managed in code is invisible to Terraform.
</details>

<details><summary><b>9. What is the refresh step and can you skip it?</b></summary>

Before planning, Terraform reads real objects to update its view. `-refresh=false` skips it (faster on huge projects) but you may miss drift.
</details>

---

## Day 3 checklist

- [ ] Step 01: read the state with `jq`, `state list`, `state show`; saw `serial` and `.backup`; saw "2 to add" when state was moved away
- [ ] Step 02: renamed with `moved {}` (0 destroy), forgot with `state rm`, re-adopted with `import`
- [ ] Step 03: created drift by CLI, found it with `plan -refresh-only`, reverted it with `apply`
- [ ] Step 03: saw the blind spot (unmanaged SG rule)
- [ ] Destroyed everything (`aws s3 ls --profile terraform | grep tfday3` prints nothing)
- [ ] Pushed to Git with no `.tfstate` files

---

← [Day 2: Providers and Versions](../Day-2-Providers-And-Versions/README.md) · Next: Day 4: Remote Backend in S3 *(coming next)*
