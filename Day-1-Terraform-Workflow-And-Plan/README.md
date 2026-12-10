# Terraform Day 1: The Workflow and Reading Plan Output

> Goal: use every everyday Terraform command with confidence, and read a `plan` like a reviewer: know **exactly** what will be created, changed, replaced or deleted before you type `yes`.
>
> Prerequisite: [Day 0](../Day-0-Writing-Terraform-Code/README.md) done (AWS CLI profile `terraform` works).
>
> 💰 Cost: **₹0**. Only empty S3 buckets and a security group. Still run `terraform destroy` at the end of each step.

---

## What you will do

| Step | Folder | You learn | Creates in AWS |
|------|--------|-----------|----------------|
| 01 | [`step-01-fmt-validate`](step-01-fmt-validate/) | `fmt`, `validate`, fixing errors before AWS is touched | nothing |
| 02 | [`step-02-saved-plan`](step-02-saved-plan/) | `plan -out`, `show`, `apply tfplan`, `-var`, `-auto-approve`, `plan -destroy` | 1 S3 bucket |
| 03 | [`step-03-reading-plan-symbols`](step-03-reading-plan-symbols/) | `+` `~` `-/+` `-`, "known after apply", `-detailed-exitcode` | 2 S3 buckets + 1 security group |

---

## 1. What it is

The Terraform workflow is a fixed loop. Every team, every company, every pipeline runs the same commands in the same order:

```mermaid
flowchart LR
    W[Write .tf] --> F[fmt] --> V[validate] --> I[init] --> P[plan -out tfplan] --> R{Review}
    R -- looks right --> A[apply tfplan]
    R -- wrong --> W
    A --> W
    A -. lab finished .-> D[destroy]
```

| Command | What it does | Touches AWS? |
|---------|--------------|--------------|
| `terraform fmt` | Fixes spacing and alignment | No |
| `terraform init` | Downloads the provider, sets up the backend | No (only downloads) |
| `terraform validate` | Checks syntax, names, types, required arguments | No |
| `terraform plan` | Compares code vs state vs real AWS, shows the diff | **Reads** only |
| `terraform plan -out=tfplan` | Same, and saves the exact plan to a file | Reads only |
| `terraform show tfplan` | Prints a saved plan | No |
| `terraform apply tfplan` | Applies exactly the saved plan, no question asked | **Writes** |
| `terraform apply` | Makes a new plan, asks `yes`, then applies | Writes |
| `terraform destroy` | Deletes everything in state (asks `yes`) | Writes |
| `terraform output` | Prints outputs from state | No |

## 2. Why it matters

- `fmt` and `validate` catch mistakes in **seconds**, before anything reaches AWS.
- `plan` is the **only safety net**. One misread `-/+` can delete a production database.
- `plan -out` guarantees that what was reviewed is what gets applied. Without it, something can change between your review and your `apply`.

## 3. Real enterprise example

At a Pune insurance company, every Terraform change goes through a pull request. The pipeline runs `fmt -check`, `validate`, and `plan -out=tfplan`, then posts the plan in the PR. A senior engineer looks for one thing first: **any `-/+` or `-` on a database, bucket or load balancer**. After approval, the pipeline runs `apply tfplan`: the reviewed file, not a fresh plan. Nobody runs `apply` from a laptop on production.

---

## Step 01: fmt and validate (creates nothing)

`main.tf` in this folder is broken on purpose: ugly spacing and 2 real errors.

```bash
cd step-01-fmt-validate
terraform fmt -check      # lists files that need formatting, exit code 3
terraform fmt             # fixes them
terraform fmt -diff       # (optional) shows what it would change

terraform init
terraform validate        # shows 2 errors
```

Read each error. Terraform tells you the file, the line and usually the fix. Fix them yourself, then run `terraform validate` again until you see:

```text
Success! The configuration is valid.
```

<details><summary>Answer (try first!)</summary>

1. `force_destory` → `force_destroy` (typo: "Unsupported argument ... Did you mean force_destroy?")
2. `var.projekt` → `var.project` ("Reference to undeclared input variable")
</details>

> `validate` checks the code is **correct Terraform**. It does **not** check AWS: a bucket name that is already taken, or a missing permission, only fails at `apply`.

There is nothing to destroy here (nothing was created).

---

## Step 02: Saved plans and useful flags

```bash
cd ../step-02-saved-plan
terraform init

# 1. Save the plan to a file
terraform plan -out=tfplan

# 2. Look at it again later (or let a reviewer read it)
terraform show tfplan
terraform show -json tfplan > tfplan.json   # machine-readable, used by tools like Checkov / OPA

# 3. Apply EXACTLY that plan: no "yes" prompt, because you already reviewed it
terraform apply tfplan
terraform output bucket_name
```

Now pass a variable on the command line and see the plan change:

```bash
terraform plan -var="owner=priya"            # ~ update in-place on the Owner tag
terraform apply -var="owner=priya" -auto-approve
```

> ⚠️ `-auto-approve` skips the `yes` question. Fine in a lab or in a pipeline **after** review. Never on production from your laptop.

Try to apply a stale plan file:

```bash
terraform apply tfplan
# Error: Saved plan is stale
```
Terraform refuses because the state changed after the plan was saved. This protects you.

Preview a destroy, then destroy:

```bash
terraform plan -destroy        # shows what destroy would delete, deletes nothing
terraform destroy
```

---

## Step 03: Read every plan symbol

This folder has 2 buckets and 1 security group. Three variables let you trigger each kind of change **without editing code**.

### 3a. `+` create

```bash
cd ../step-03-reading-plan-symbols
terraform init
terraform plan
```

```text
  # aws_s3_bucket.app will be created
  + resource "aws_s3_bucket" "app" {
      + arn           = (known after apply)
      + bucket        = (known after apply)
      + bucket_prefix = "tfday1-app-"
      ...
Plan: 3 to add, 0 to change, 0 to destroy.
```

`(known after apply)` = AWS decides this value (ID, ARN, full name), so Terraform can't know it yet.

```bash
terraform apply      # type yes
```

### 3b. `~` update in-place

```bash
terraform plan -var="owner=priya"
```
```text
  # aws_s3_bucket.app will be updated in-place
  ~ resource "aws_s3_bucket" "app" {
      ~ tags = {
          ~ "Owner"   = "sandeep" -> "priya"
```
Same resource, same ID, only a setting changes. **Safe.**

### 3c. `-/+` destroy and then create replacement

```bash
terraform plan -var="sg_description=Changed description"
```
```text
  # aws_security_group.web must be replaced
-/+ resource "aws_security_group" "web" {
      ~ description = "Day 1 web security group" -> "Changed description" # forces replacement
      ~ id          = "sg-0abc..." -> (known after apply)
```
AWS can't edit some settings, so Terraform **deletes and recreates**. Look for `# forces replacement` to see which line causes it. **Dangerous** on anything with data (databases, disks, buckets with files).

### 3d. `-` destroy

```bash
terraform plan -var="create_log_bucket=false"
```
```text
  # aws_s3_bucket.logs[0] will be destroyed
  - resource "aws_s3_bucket" "logs" {
```
**Read every `-` line twice.**

### 3e. The summary line and exit codes

Always read the last line first:
```text
Plan: 1 to add, 0 to change, 1 to destroy.
```
`1 to add, 1 to destroy` on the same resource = a replacement.

Pipelines use exit codes:
```bash
terraform plan -detailed-exitcode; echo "exit code: $?"
# 0 = no changes   1 = error   2 = there are changes
```

### Symbol cheat sheet

| Symbol | Meaning | Risk |
|--------|---------|------|
| `+` | create | Low |
| `~` | update in-place (same ID) | Low |
| `-/+` | delete, then create new (new ID) | **High** |
| `+/-` | create new first, then delete (`create_before_destroy`, Day 9) | Medium |
| `-` | delete | **High** |
| `<=` | read a data source during apply | None |
| `(known after apply)` | value decided by AWS | Info |
| `# forces replacement` | this line causes `-/+` | Look here first |

### Clean up

```bash
terraform destroy    # type yes
aws s3 ls --profile terraform | grep tfday1          # should print nothing
```

---

## Common mistakes

| Mistake | What happens | Fix |
|---------|--------------|-----|
| Running `apply` without reading the plan | Surprise deletes | Read the summary line, then search for `-/+` and `-` |
| Thinking `validate` means "will work in AWS" | Apply fails on name clashes or permissions | `validate` = syntax only, `plan`/`apply` talk to AWS |
| Committing `tfplan` to Git | Saved plans can contain secrets | `tfplan` is in `.gitignore` |
| `-auto-approve` on production | No last chance to stop | Only in labs or in a pipeline after review |
| Ignoring `# forces replacement` | Server or database gets a new ID, data lost | Change the code so the field is not changed, or plan a migration |
| Using `-target` every day | State drifts from code | Only for emergencies; always run a full plan after |

---

## The command cheat sheet

```bash
terraform fmt -recursive            # format all folders
terraform fmt -check                # CI: fail if not formatted
terraform init                      # first time, or after adding a provider/backend
terraform validate
terraform plan -out=tfplan
terraform show tfplan
terraform apply tfplan
terraform apply -var="key=value"
terraform apply -var-file="dev.tfvars"
terraform plan -destroy
terraform destroy
terraform output                    # all outputs
terraform output -raw bucket_name   # one value, no quotes (for scripts)
terraform plan -detailed-exitcode   # 0 none, 1 error, 2 changes
```

---

## Interview questions for Day 1

<details><summary><b>1. What is the difference between terraform plan and terraform apply?</b></summary>

`plan` only reads: it compares code, state and real infrastructure and shows the changes. `apply` makes the changes (after asking `yes`, unless given a saved plan or `-auto-approve`).
</details>

<details><summary><b>2. Why use terraform plan -out?</b></summary>

So the exact reviewed plan is what gets applied. `apply tfplan` does not re-plan; if state changed since, Terraform refuses with "Saved plan is stale". Standard in CI/CD.
</details>

<details><summary><b>3. What does validate check, and what does it not check?</b></summary>

It checks syntax, references, types and required arguments locally. It does not call AWS, so it can't catch name clashes, quotas or permission errors.
</details>

<details><summary><b>4. What is the difference between ~ and -/+ in a plan?</b></summary>

`~` updates the existing resource in place (same ID). `-/+` deletes and recreates it (new ID) because the changed attribute can't be updated; the plan marks that attribute with `# forces replacement`.
</details>

<details><summary><b>5. What does "(known after apply)" mean?</b></summary>

The value is assigned by the provider at creation time (ID, ARN, IP), so it can't be shown during plan.
</details>

<details><summary><b>6. How would a pipeline know if a plan has changes?</b></summary>

`terraform plan -detailed-exitcode`: exit 0 = no changes, 1 = error, 2 = changes present.
</details>

<details><summary><b>7. When is terraform fmt -check used?</b></summary>

In CI, to fail the build if code isn't formatted. It changes nothing and returns exit code 3 when files need formatting.
</details>

<details><summary><b>8. Is -target safe to use regularly?</b></summary>

No. It applies only part of the graph, so state can drift from code. Use it for rare emergencies and follow with a full plan.
</details>

---

## Day 1 checklist

- [ ] Step 01: `fmt -check` failed, `fmt` fixed it, I fixed both `validate` errors myself
- [ ] Step 02: applied a saved plan, saw "Saved plan is stale", used `-var` and `plan -destroy`
- [ ] Step 03: saw `+`, `~`, `-/+` and `-` with my own eyes and found `# forces replacement`
- [ ] I know exit codes 0, 1, 2 of `-detailed-exitcode`
- [ ] Destroyed everything (`aws s3 ls --profile terraform | grep tfday1` prints nothing)

---

← [Day 0: Writing Terraform Code](../Day-0-Writing-Terraform-Code/README.md) · Next: Day 2: Providers and Versions *(coming next)*
