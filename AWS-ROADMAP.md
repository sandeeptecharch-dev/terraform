# Terraform on AWS: Day-wise Plan

AWS only, free tier, region `ap-south-1` (Mumbai). One folder per day: `Day-N-<Topic>/`. Every lab ends with `terraform destroy`.

| Day | Folder | Topic | Status |
|-----|--------|-------|--------|
| 0 | `Day-0-Writing-Terraform-Code` | Provider, first resource, variables, outputs, locals, data sources, EC2, VPC mini project | ✅ |
| 1 | `Day-1-Terraform-Workflow-And-Plan` | `fmt`, `validate`, `plan -out`, saved plans, reading `+ ~ -/+ -`, exit codes, `destroy` | ✅ |
| 2 | `Day-2-Providers-And-Versions` | Version constraints, `.terraform.lock.hcl`, `init -upgrade`, two regions with `alias`, `default_tags` | ⏳ |
| 3 | `Day-3-State-Basics-And-Drift` | What is in state, `state list/show/mv/rm`, drift, `plan -refresh-only` | ⏳ |
| 4 | `Day-4-Remote-Backend-S3` | S3 backend, native S3 locking (`use_lockfile`), `force-unlock`, migrating local → S3 | ⏳ |
| 5 | `Day-5-Import-Existing-Resources` | `import {}` blocks, `-generate-config-out`, `terraform import` (old way) | ⏳ |
| 6 | `Day-6-Modules` | Write your own VPC module, inputs/outputs, Registry modules | ⏳ |
| 7 | `Day-7-Workspaces-And-Environments` | Workspaces vs folders vs tfvars for dev/prod | ⏳ |
| 8 | `Day-8-Count-ForEach-DependsOn` | `count` vs `for_each`, `depends_on`, dynamic blocks | ⏳ |
| 9 | `Day-9-Lifecycle-Rules` | `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by` | ⏳ |
| 10 | `Day-10-Provisioners` | `local-exec`, `remote-exec`, `terraform_data`, why they are a last resort | ⏳ |
| 11 | `Day-11-Replace-And-Taint` | `apply -replace=ADDRESS` vs old `taint` | ⏳ |
| 12 | `Day-12-Sensitive-Values-And-Secrets` | `sensitive`, secrets in state, SSM Parameter Store | ⏳ |
| 13 | `Day-13-CICD-GitHub-Actions-OIDC` | `terraform plan` in GitHub Actions with OIDC, no stored keys (builds on `aws-sts-and-profiles/`) | ⏳ |
| 14 | `Day-14-Mini-Project` | VPC + EC2 + S3 backend using your own modules, dev and prod | ⏳ |
| 15 | `Day-15-Interview-Revision` | Top Terraform interview questions and scenarios | ⏳ |
