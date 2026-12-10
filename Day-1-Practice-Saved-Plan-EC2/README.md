# Day 1 Practice: Saved Plan Workflow on EC2

> **The rule real teams follow:** review a plan, save it, and apply **that exact file**. Nothing more, nothing less.
>
> ```bash
> terraform plan -out=tfplan
> terraform apply tfplan
> ```
>
> 💰 Cost: ₹0 on the AWS free plan (1 × `t3.micro`, `ap-south-1`). Destroy at the end (step 9).

## What gets built

```text
Default VPC
└── Security group (port 80)
    └── EC2 t3.micro  →  nginx page "Deployed with terraform apply tfplan"
```

| File | What |
|------|------|
| `providers.tf` | AWS provider, Mumbai |
| `variables.tf` | region, profile, instance type, owner tag |
| `main.tf` | AMI lookup, security group, EC2 |
| `outputs.tf` | instance id, website URL |
| `Jenkinsfile` | the same workflow as a pipeline |
| `.gitignore` | keeps `tfplan` and state out of Git |

---

## Part A: Practise on your laptop

**1. Go to the folder and pick your AWS profile**
```bash
cd Day-1-Practice-Saved-Plan-EC2
export AWS_PROFILE=terraform          # PowerShell: $env:AWS_PROFILE="terraform"
aws sts get-caller-identity           # must show your account
```

**2. Init, format, validate**
```bash
terraform init
terraform fmt -check
terraform validate
```

**3. Plan and SAVE it**
```bash
terraform plan -out=tfplan
```
Last line should say `Plan: 4 to add, 0 to change, 0 to destroy.`

**4. Review the saved plan (as a reviewer would)**
```bash
terraform show tfplan
terraform show -no-color tfplan > tfplan.txt     # a file you can share
```
Check: 1 instance, 1 security group, 2 rules. Type is `t3.micro`. No `-` or `-/+`.

**5. Apply the saved plan**
```bash
terraform apply tfplan
```
No `yes` question: you already approved it in step 4. Wait ~1 minute, then:
```bash
terraform output website_url       # open it in the browser
```

**6. See a stale plan get rejected**
```bash
terraform plan -var="owner=priya" -out=tfplan     # plan A: ~ update Owner tag
terraform apply -var="owner=ravi" -auto-approve   # someone else changes things first
terraform apply tfplan                             # try plan A now
```
You get `Error: Saved plan is stale`. Terraform refuses because the infrastructure changed after plan A was made. **This is the safety you get from saved plans.** Make a fresh plan and apply it:
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

**7. Compare: plain `apply` vs `apply tfplan`**

| `terraform apply` | `terraform apply tfplan` |
|-------------------|--------------------------|
| Makes a **new** plan right now | Uses the plan you saved earlier |
| Asks `yes` | Doesn't ask (already reviewed) |
| What you approve may differ from what a reviewer saw | Applies exactly what was reviewed |
| OK for labs | Used in Jenkins / GitHub Actions / production |

**8. Saved plan for destroy**
```bash
terraform plan -destroy -out=tfplan
terraform show tfplan                # 4 to destroy
```

**9. Apply it (clean up)**
```bash
terraform apply tfplan
aws ec2 describe-instances --filters "Name=tag:Name,Values=saved-plan-web" \
  "Name=instance-state-name,Values=running" --query "Reservations[].Instances[].InstanceId"
# should print []
```

---

## Part B: The same thing in Jenkins

```mermaid
flowchart LR
    A[Init + fmt + validate] --> B[Plan -out=tfplan]
    B --> C[Archive tfplan.txt]
    C --> D{Human approves}
    D -- Yes --> E[apply tfplan]
    D -- No / timeout --> F[Stop, nothing changes]
```

What the [`Jenkinsfile`](Jenkinsfile) does:

| Stage | Command | Why |
|-------|---------|-----|
| Init & Validate | `init`, `fmt -check`, `validate` | Fail fast, no AWS changes |
| Plan | `plan -out=tfplan`, `show tfplan > tfplan.txt` | Save the plan, give reviewers a readable copy |
| Approve | `input` step | A human reads `tfplan.txt` under **Build Artifacts** and clicks **Yes** |
| Apply | `apply tfplan` | Applies the reviewed plan; if AWS changed meanwhile, it fails as stale |

To try it:
1. Jenkins needs `terraform` installed on the agent and the **Pipeline** plugin.
2. **Manage Jenkins → Credentials** → add two **Secret text** items: `aws-access-key-id` and `aws-secret-access-key` (your `terraform` IAM user's keys).
3. **New Item → Pipeline** → *Pipeline script from SCM* → your Git repo → Script Path: `Day-1-Practice-Saved-Plan-EC2/Jenkinsfile`.
4. **Build with Parameters** → `ACTION=apply` → open `tfplan.txt` in the build's artifacts → click **Yes, apply this plan**.
5. When done: **Build with Parameters** → `ACTION=destroy`.

> ⚠️ Practice-only shortcut: the state file stays in the Jenkins workspace. If someone wipes the workspace, Terraform forgets the EC2 (it keeps running and you'd delete it by hand). Real pipelines keep state in S3: that's **Day 4**.

---

## Part C: Save it to Git

```bash
cd <your terraform repo>                 # folder that has Day-0-Writing-Terraform-Code
# unzip Day-1-Practice-Saved-Plan-EC2.zip here
git status                               # tfplan / *.tfstate must NOT be listed
git add Day-1-Practice-Saved-Plan-EC2
git commit -m "Day 1 practice: saved plan workflow on EC2 + Jenkinsfile"
git push origin main
```

If `tfplan` or `terraform.tfstate` show up in `git status`, the `.gitignore` is missing. Stop and fix it before committing.

---

## Common mistakes

| Mistake | Fix |
|---------|-----|
| Committing `tfplan` | It can contain secrets. It's in `.gitignore` |
| Planning in one folder, applying in another | Apply in the same folder, same Terraform version, after the same `init` |
| Running `terraform apply` (no file) in Jenkins | Always `apply tfplan`, otherwise the approval means nothing |
| Two pipeline runs at the same time | `disableConcurrentBuilds()` in the Jenkinsfile; S3 locking on Day 4 |
| Forgetting to destroy | Step 9 / `ACTION=destroy` |

## Interview one-liners

- **Why `plan -out`?** So the reviewed plan is exactly what's applied.
- **What if infra changes after the plan?** `apply tfplan` fails with "Saved plan is stale"; re-plan.
- **Can you edit a tfplan?** No, it's a binary snapshot. Read it with `terraform show`.
- **Where is the approval in CI/CD?** Between the plan stage and `apply tfplan` (Jenkins `input`, GitHub environments).
