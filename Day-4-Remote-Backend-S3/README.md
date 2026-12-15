# Terraform Day 4: Remote Backend in S3

![Day 4: Remote Backend in S3 at a glance](images/day-4-remote-backend-s3.png)

> Goal: move state off your laptop into an S3 bucket, so your teammate and Jenkins share **one** state, two people can never apply at the same time (**locking**), and a broken state can be rolled back (**versioning**).
>
> Prerequisite: [Day 3](../Day-3-State-Basics-And-Drift/README.md) done. **Terraform 1.10 or newer** (`terraform version`): S3 native locking needs it.
>
> 💰 Cost: **₹0** on the free plan. A few KB in S3 and a handful of requests. Destroy at the end (order matters, see the end of Step 03).

---

## What you will do

| Step | Folder | You learn | Creates in AWS |
|------|--------|-----------|----------------|
| 01 | [`step-01-create-state-bucket`](step-01-create-state-bucket/) | A safe state bucket: versioning, encryption, no public access | 1 S3 bucket (kept until the end) |
| 02 | [`step-02-app-with-s3-backend`](step-02-app-with-s3-backend/) | `backend "s3"`, `backend.hcl`, state in S3, **locking**, `force-unlock` | 1 bucket, 1 security group |
| 03 | [`step-03-migrate-local-to-s3`](step-03-migrate-local-to-s3/) | Move an existing local state into S3 with `init -migrate-state`, roll back with versions | 1 bucket |

---

## 1. What it is

A **backend** decides **where** state is stored and **how** it's locked.

| | Local backend (Days 0 to 3) | S3 backend (from today) |
|---|---|---|
| Where | `terraform.tfstate` on your laptop | `s3://<bucket>/<key>` |
| Team can share it | ❌ | ✅ |
| Locking | Only on your machine | ✅ `<key>.tflock` object in S3 |
| History / rollback | Only 1 `.backup` | ✅ Every version (S3 versioning) |
| Encrypted | ❌ | ✅ |
| Survives a lost laptop | ❌ | ✅ |

```mermaid
sequenceDiagram
    participant S as Sandeep (laptop)
    participant P as Priya (laptop)
    participant B as S3 bucket
    S->>B: create terraform.tfstate.tflock ✅
    S->>B: read terraform.tfstate
    P->>B: create terraform.tfstate.tflock ❌ already exists
    Note over P: Error acquiring the state lock<br/>(waits or stops)
    S->>B: write new terraform.tfstate (new version)
    S->>B: delete .tflock
    P->>B: create .tflock ✅ now Priya can plan
```

**About DynamoDB:** older tutorials use a DynamoDB table for locking (`dynamodb_table = ...`). Since Terraform 1.10, S3 can lock by itself with `use_lockfile = true`, and the DynamoDB option is deprecated. You'll still see it in older company repos, so know both names.

## 2. Why it matters

- Two people with two local state files = two different "truths". The second apply can **destroy or duplicate** what the first one built.
- Without locking, two applies at the same moment can **corrupt** state.
- Jenkins (Day 1 practice) needs the state somewhere other than its workspace, or wiping the workspace makes Terraform forget everything.
- A bad apply or a broken state can be rolled back from an older S3 version.

## 3. Real enterprise example

A Chennai logistics company has one state bucket per AWS account, e.g. `tfstate-<account-id>-ap-south-1`, with versioning, encryption, public access blocked, and a bucket policy so only the CI role and two platform engineers can read it. Every project uses a different `key`: `network/prod/terraform.tfstate`, `eks/prod/terraform.tfstate`, `app-orders/dev/terraform.tfstate`. Jenkins and engineers share these. When a pipeline was killed mid-apply last quarter, the on-call engineer checked that nothing was still running, then used `terraform force-unlock` with the lock ID from the error.

---

## Step 01: Create the state bucket (local state, on purpose)

The state bucket must exist **before** any project can use it, so this tiny project keeps its own state locally (chicken-and-egg).

```bash
cd step-01-create-state-bucket
terraform init
terraform apply
terraform output state_bucket        # e.g. tfstate-123456789012-ap-south-1
```
Check the safety settings:
```bash
B=$(terraform output -raw state_bucket)
aws s3api get-bucket-versioning --bucket "$B" --profile terraform           # "Status": "Enabled"
aws s3api get-bucket-encryption --bucket "$B" --profile terraform           # AES256
aws s3api get-public-access-block --bucket "$B" --profile terraform         # all true
```
**Leave this bucket running** until the end of Step 03.

---

## Step 02: A project that keeps its state in S3

### 2a. Point it at your bucket

`backend "s3" {}` in `providers.tf` is empty on purpose: **backend blocks can't use variables**, so values go in `backend.hcl`. Put your account id in it:
```bash
cd ../step-02-app-with-s3-backend
ACCOUNT=$(aws sts get-caller-identity --profile terraform --query Account --output text)
sed -i "s/123456789012/$ACCOUNT/" backend.hcl            # macOS: sed -i '' "s/.../.../" backend.hcl
cat backend.hcl
```

### 2b. Init and apply

```bash
terraform init -backend-config=backend.hcl
# Successfully configured the backend "s3"!
terraform apply
ls                                          # NO terraform.tfstate here!
aws s3 ls "s3://tfstate-$ACCOUNT-ap-south-1/day4/app/" --profile terraform
# terraform.tfstate
terraform state list                        # still works: reads from S3
```

### 2c. See locking work (2 terminals)

**Terminal 1:**
```bash
terraform destroy
# stop at the "Enter a value:" prompt. Don't type anything. The lock is held.
# (destroy is used only because it always asks a question; you will answer "no")
```
**Terminal 2** (same folder):
```bash
aws s3 ls "s3://tfstate-$ACCOUNT-ap-south-1/day4/app/" --profile terraform
# terraform.tfstate
# terraform.tfstate.tflock      ← the lock
terraform plan
# Error: Error acquiring the state lock
# Lock Info:
#   ID:        3f2a...-....
#   Path:      tfstate-.../day4/app/terraform.tfstate
#   Who:       sandeep@laptop
#   Operation: OperationTypeApply
```
Back in **Terminal 1**, type `no` (nothing is destroyed). The lock is released. Terminal 2 `terraform plan` now works.

Wait instead of failing:
```bash
terraform plan -lock-timeout=60s      # retries for up to 60 s
```

### 2d. Stale lock and `force-unlock`

If Terraform crashes or Jenkins is killed mid-apply, the `.tflock` is left behind. Simulate it:
```bash
# Terminal 1: run terraform destroy and leave it at the prompt.
# Terminal 2: kill it hard
pkill -9 terraform                          # Windows: taskkill /F /IM terraform.exe
terraform plan                              # Error acquiring the state lock -> copy the ID
terraform force-unlock <LOCK_ID>            # type yes
terraform plan                              # works again
```
> ⚠️ Only `force-unlock` when you're **sure** nobody is still applying. Unlocking a live apply can corrupt state.

Keep this project's resources for now; you'll destroy at the end.

---

## Step 03: Migrate an existing local state into S3

Real situation: a project started on someone's laptop and now must move to S3 **without** recreating anything.

### 3a. Start local
```bash
cd ../step-03-migrate-local-to-s3
sed -i "s/123456789012/$ACCOUNT/" backend.hcl
terraform init
terraform apply
ls terraform.tfstate                         # local state exists
```

### 3b. Switch on the backend and migrate
In `providers.tf`, remove the `#` from the 3 `backend "s3"` lines. Then:
```bash
terraform init -migrate-state -backend-config=backend.hcl
# Do you want to copy existing state to the new backend?  -> yes
terraform plan                               # No changes. Same bucket, now tracked from S3.
aws s3 ls "s3://tfstate-$ACCOUNT-ap-south-1/day4/migrated/" --profile terraform
```
The old local `terraform.tfstate` is now empty; delete it (and its `.backup`) so nobody uses it by mistake:
```bash
rm -f terraform.tfstate terraform.tfstate.backup
```

> Notice: `backend.hcl` here has **no `key`**. The key lives in `providers.tf`, so one shared `backend.hcl` can serve many projects. This is a common company pattern.

### 3c. Roll back with versions (read only)
```bash
aws s3api list-object-versions --bucket "tfstate-$ACCOUNT-ap-south-1" \
  --prefix day4/app/terraform.tfstate --profile terraform \
  --query "Versions[].{id:VersionId,latest:IsLatest,time:LastModified}" --output table
```
Each apply in Step 02 made a new version. To restore an older one in an emergency you'd download it (`aws s3api get-object --version-id ...`) and `terraform state push` it. Just look today; don't push.

### Clean up (in this order)
```bash
cd ../step-03-migrate-local-to-s3 && terraform destroy
cd ../step-02-app-with-s3-backend && terraform destroy
cd ../step-01-create-state-bucket && terraform destroy     # last: deletes the state bucket and all versions
aws s3 ls --profile terraform | grep -E "tfday4|tfstate-"   # prints nothing
```
> Destroy the apps **first**. If the state bucket goes first, Steps 02 and 03 lose their state and their resources become orphans.

---

## Common mistakes

| Mistake | What happens | Fix |
|---------|--------------|-----|
| Using `var.` inside `backend "s3" {}` | `Variables may not be used here` | Use `-backend-config=backend.hcl` |
| Same `key` for two projects | They overwrite each other's state | One unique `key` per project + environment |
| State bucket without versioning | A bad write can't be undone | Enable versioning (Step 01) |
| State bucket public or readable by everyone | Secrets in state leak | Public access block + tight bucket policy |
| Changing backend and running plain `init` | `Backend configuration changed` error | `init -migrate-state` (copy) or `init -reconfigure` (start fresh, don't copy) |
| `force-unlock` while someone is applying | Corrupted state | Confirm with the person/pipeline first |
| Creating the state bucket in the same project that uses it | Chicken-and-egg: init fails | Separate bootstrap project (Step 01) |
| Deleting the state bucket before the apps | Orphan resources | Destroy apps first |
| Terraform older than 1.10 with `use_lockfile` | `Unsupported argument` | Upgrade Terraform (or use the old `dynamodb_table`) |

---

## The command cheat sheet

```bash
terraform init -backend-config=backend.hcl     # connect to S3
terraform init -migrate-state                  # copy state to the new backend
terraform init -reconfigure                    # switch backend, do NOT copy state
terraform plan -lock-timeout=60s               # wait for a lock instead of failing
terraform force-unlock <LOCK_ID>               # remove a stale lock (careful)
terraform state pull > backup.tfstate          # download current remote state
terraform state push backup.tfstate            # upload state (emergencies only)
```

---

## Push Day 4 to Git

```bash
cd <your terraform repo>                       # folder that has Day-0-Writing-Terraform-Code
# unzip Day-4-Remote-Backend-S3.zip here
git status                                     # no .tfstate, no .terraform/
git add Day-4-Remote-Backend-S3
git commit -m "Day 4: Terraform remote backend in S3 (versioning, encryption, native locking, migration)"
git push origin main
```
`backend.hcl` holds a bucket name and account id, not secrets, so committing it is normal. If your repo is public and you'd rather not show your account id, keep the `123456789012` placeholder in Git and edit it only locally.

---

## Interview questions for Day 4

<details><summary><b>1. Why use a remote backend?</b></summary>

So a team and CI/CD share one state, with locking, encryption, versioning and no dependence on one laptop.
</details>

<details><summary><b>2. How does state locking work with S3?</b></summary>

With `use_lockfile = true` (Terraform 1.10+), Terraform creates `<key>.tflock` in the bucket using a conditional write; if it already exists, the second run fails with "Error acquiring the state lock". The lock is deleted at the end of the operation. Older setups use a DynamoDB table (`dynamodb_table`), now deprecated.
</details>

<details><summary><b>3. Can you use variables in the backend block? How do you handle different environments?</b></summary>

No: the backend is set up before variables are read. Use partial configuration: `terraform init -backend-config=backend.hcl` (or `-backend-config="key=..."`), one file per environment.
</details>

<details><summary><b>4. -migrate-state vs -reconfigure?</b></summary>

`-migrate-state` copies existing state into the new backend. `-reconfigure` switches backend and ignores the old state (no copy).
</details>

<details><summary><b>5. A pipeline crashed and now every plan says the state is locked. What do you do?</b></summary>

Confirm nothing is still running (check CI, ask the person in Lock Info "Who"), then `terraform force-unlock <ID>`. Then run a plan to check the state is consistent.
</details>

<details><summary><b>6. How do you recover a corrupted or wrongly changed remote state?</b></summary>

S3 versioning: list object versions, download the last good one, and `terraform state push` it (or restore that version in S3). Then plan to confirm.
</details>

<details><summary><b>7. Where does the state bucket itself come from?</b></summary>

A small bootstrap project (local state or created once by hand/CloudFormation) creates it with versioning, encryption, public access block and `prevent_destroy`.
</details>

<details><summary><b>8. What settings make a state bucket secure?</b></summary>

Versioning, server-side encryption (SSE-S3 or SSE-KMS), all public access blocked, a bucket policy limited to CI roles and admins, TLS-only access, and `prevent_destroy` on the bucket.
</details>

---

## Day 4 checklist

- [ ] Step 01: state bucket with versioning, encryption and public access block
- [ ] Step 02: state lives in S3, no local `terraform.tfstate`
- [ ] Step 02: saw "Error acquiring the state lock" and the `.tflock` object
- [ ] Step 02: cleared a stale lock with `force-unlock`
- [ ] Step 03: migrated local state to S3 with `init -migrate-state`, plan showed no changes
- [ ] Step 03: listed old state versions in S3
- [ ] Destroyed in the right order: apps first, state bucket last

---

← [Day 3: State Basics and Drift](../Day-3-State-Basics-And-Drift/README.md) · Next: Day 5: Import Existing Resources *(coming next)*
