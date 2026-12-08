# Terraform Day 0: Introduction and Setup

> **Week 10 of the DevOps roadmap.** Goal for today: understand *what* Terraform is, *why* teams use it, *how* it works inside, and get your laptop ready (Terraform + AWS CLI + an IAM user).

---

## Table of contents

1. [What is Terraform?](#1-what-is-terraform)
2. [What is Infrastructure as Code (IaC)?](#2-what-is-infrastructure-as-code-iac)
3. [Why do we need Terraform?](#3-why-do-we-need-terraform)
4. [Terraform vs Ansible](#4-terraform-vs-ansible)
5. [Other IaC tools](#5-other-iac-tools)
6. [Terraform architecture](#6-terraform-architecture)
7. [The core workflow](#7-the-core-workflow-init--plan--apply--destroy)
8. [Project files you will see everywhere](#8-project-files-you-will-see-everywhere)
9. [HCL in 2 minutes](#9-hcl-the-terraform-language-in-2-minutes)
10. [Setup: install Terraform](#10-setup-install-terraform)
11. [Setup: AWS CLI and IAM user](#11-setup-aws-cli-and-an-iam-user-for-terraform)
12. [Your first Terraform run (S3 bucket)](#12-your-first-terraform-run-hello-s3)
13. [Day-wise learning plan](#13-day-wise-learning-plan)
14. [Interview questions for Day 0](#14-interview-questions-for-day-0)
15. [Day 0 checklist](#15-day-0-checklist)

---

## 1. What is Terraform?

**Terraform is a tool that creates cloud infrastructure from code.**

Instead of logging into the AWS console and clicking buttons to create a server, you **write what you want in a file**, and Terraform **builds it for you**.

```hcl
resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t2.micro"
}
```

That small block says: *"I want one EC2 server of size t2.micro."* Run `terraform apply` and the server appears in AWS.

Key facts:

| Fact | Detail |
|------|--------|
| Made by | HashiCorp |
| Language | HCL (HashiCorp Configuration Language), files end in `.tf` |
| Style | **Declarative**: you describe the *end result*, Terraform works out the steps |
| Works with | AWS, Azure, GCP, Kubernetes, GitHub, Datadog and thousands more (through *providers*) |
| Remembers what it built | In a **state file** (`terraform.tfstate`) |
| Open-source fork | **OpenTofu** (same commands, `tofu` instead of `terraform`) |

> **Simple analogy:** Terraform is like an architect's blueprint. You hand over the drawing, and the builder makes the building match the drawing. Change the drawing, and the builder changes only what is different.

---

## 2. What is Infrastructure as Code (IaC)?

**IaC = managing servers, networks, databases, etc. using code files instead of manual clicks.**

How IaC works:

```mermaid
flowchart LR
    A[Write code<br/>.tf files] --> B[Store in Git<br/>review + history]
    B --> C[Tool reads code<br/>Terraform]
    C --> D[Calls cloud APIs<br/>AWS / Azure / GCP]
    D --> E[Real infrastructure<br/>EC2, VPC, S3...]
```

Benefits of IaC:

- **Repeatable**: create the same setup for dev, test and prod with one command.
- **Version controlled**: every change is in Git, so you know *who* changed *what* and *when*.
- **Reviewable**: changes go through pull requests like application code.
- **Fast**: building 50 servers takes the same effort as building 1.
- **Less human error**: no forgotten checkbox in the console.
- **Easy cleanup**: `terraform destroy` removes everything it created (saves cost in labs).

---

## 3. Why do we need Terraform?

### The problem with manual work ("ClickOps")

| Manual (console clicks) | With Terraform |
|-------------------------|----------------|
| Slow, one resource at a time | Many resources in one run |
| Hard to repeat exactly | Same code = same result every time |
| No history of who changed what | Full history in Git |
| Easy to forget a setting | Settings are written in code |
| Hard to delete everything you made | `terraform destroy` |
| Knowledge lives in one person's head | Knowledge lives in the repo |

### Why Terraform specifically (and not only AWS CloudFormation)?

- **Multi-cloud**: one tool and one language for AWS, Azure, GCP and SaaS tools.
- **Plan before apply**: `terraform plan` shows exactly what will change *before* anything happens.
- **State tracking**: it knows what exists, so it only changes the difference.
- **Huge ecosystem**: thousands of providers and ready-made modules on the Terraform Registry.
- **Industry standard**: it is asked about in almost every DevOps interview.

---

## 4. Terraform vs Ansible

Both are "automation", but they solve **different jobs**.

> **Analogy:** Terraform **builds the house** (walls, rooms, plumbing). Ansible **furnishes and paints the house** (installs software, configures files).

| Point | Terraform | Ansible |
|-------|-----------|---------|
| Main job | **Provisioning**: create infrastructure (VPC, EC2, S3, IAM) | **Configuration management**: set up software *inside* servers |
| Style | Declarative (describe end state) | Mostly procedural (tasks run in order), with idempotent modules |
| State | Keeps a **state file** | **No state file**; checks the server each time |
| Language | HCL (`.tf`) | YAML (playbooks) |
| Connects via | Cloud provider **APIs** | **SSH** (Linux) / WinRM (Windows), agentless |
| Typical example | "Create 3 EC2 instances and a load balancer" | "Install Nginx on those 3 instances and copy the config" |
| Lifecycle | Create, update, **destroy** infra | Configure, update, deploy apps |

**In real projects they are used together:** Terraform creates the EC2 instances, then Ansible configures them.

```mermaid
flowchart LR
    T[Terraform<br/>creates EC2, VPC, SG] --> S[(Servers ready)]
    S --> A[Ansible<br/>installs Nginx, Java, app]
    A --> R[Running application]
```

---

## 5. Other IaC tools

| Tool | Type | Cloud |
|------|------|-------|
| **Terraform / OpenTofu** | Provisioning | Any (multi-cloud) |
| AWS CloudFormation | Provisioning | AWS only (JSON/YAML) |
| AWS CDK | Provisioning | AWS, written in Python/TypeScript etc. |
| Azure Bicep / ARM | Provisioning | Azure only |
| Pulumi | Provisioning | Any, written in real programming languages |
| Ansible | Configuration (can also provision) | Any |
| Chef / Puppet | Configuration | Any (agent based) |

---

## 6. Terraform architecture

Terraform has a few building blocks. Learn these names; interviewers love them.

```mermaid
flowchart TB
    subgraph You["You / DevOps engineer"]
        CODE[".tf files<br/>main.tf, providers.tf,<br/>variables.tf, terraform.tfvars"]
    end

    subgraph TF["Terraform (on your laptop or CI runner)"]
        CLI["Terraform CLI<br/>init / plan / apply / destroy"]
        CORE["Terraform Core<br/>reads code + state,<br/>builds dependency graph,<br/>works out the difference"]
        PROV["Providers (plugins)<br/>aws, azurerm, google,<br/>kubernetes..."]
        CLI --> CORE
        CORE <--> PROV
    end

    STATE[("State file<br/>terraform.tfstate")]
    BACKEND[("Remote backend<br/>Amazon S3 + locking")]
    CLOUD["Cloud APIs<br/>AWS EC2, S3, IAM, VPC..."]
    GIT["GitHub repo<br/>(code is stored here)"]

    GIT --> CODE
    CODE --> CLI
    CORE <--> STATE
    STATE -. stored in .-> BACKEND
    PROV --> CLOUD
```

### The parts in plain words

| Part | What it is | Simple meaning |
|------|-----------|----------------|
| **Configuration files (`.tf`)** | Your code | The blueprint |
| **Terraform CLI** | The `terraform` command you type | The remote control |
| **Terraform Core** | The engine inside the binary | The brain: compares *what you want* (code) with *what exists* (state) and makes a plan |
| **Providers** | Plugins downloaded by `terraform init` | Translators that talk to each platform's API (AWS provider talks to AWS) |
| **Resources** | Things you create (`aws_instance`, `aws_s3_bucket`) | The bricks |
| **State file** | `terraform.tfstate` (JSON) | Terraform's memory of what it built and the real IDs |
| **Backend** | Where state is stored (local disk, S3, Terraform Cloud) | The safe locker for that memory |
| **State locking** | A lock while someone runs apply | Stops two people changing the same infra at once |
| **Modules** | Reusable folders of `.tf` code | Templates/functions you can reuse |
| **Provisioners** | `file`, `remote-exec`, `local-exec` | Run scripts/commands after a resource is created (last resort) |

### Why the state file matters

- It maps your code (`aws_instance.web`) to the real thing (`i-0a1b2c3d4e`).
- Without it, Terraform would not know what it already built.
- It can contain **secrets in plain text**, so **never commit `terraform.tfstate` to Git**.
- In teams, store it in a **remote backend** like **Amazon S3**, with **locking** so two applies cannot run at once. (Newer Terraform versions can lock directly in S3 with `use_lockfile = true`; older setups used a DynamoDB table, which is now deprecated for this.)

```hcl
# Example only, covered properly on the State day
terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    use_lockfile = true
  }
}
```

### How it fits into a real team workflow

```mermaid
flowchart LR
    DEV[Engineer pushes .tf code] --> GH[GitHub<br/>Terraform repo]
    GH --> PR[Pull request<br/>terraform plan output reviewed]
    PR --> CI[CI pipeline<br/>terraform apply]
    CI --> AWS[AWS infrastructure]
    CI <--> S3[(S3 backend<br/>terraform.tfstate)]
```

---

## 7. The core workflow: init → plan → apply → destroy

```mermaid
flowchart LR
    W[Write .tf code] --> I[terraform init]
    I --> F[terraform fmt<br/>terraform validate]
    F --> P[terraform plan]
    P --> A[terraform apply]
    A --> D[terraform destroy<br/>when not needed]
```

| Command | What it does | When |
|---------|--------------|------|
| `terraform init` | Downloads providers/modules, sets up the backend, creates `.terraform/` and `.terraform.lock.hcl` | First time in a folder, or after adding a provider/module/backend |
| `terraform fmt` | Formats code neatly | Before every commit |
| `terraform validate` | Checks syntax and references | Before plan |
| `terraform plan` | Shows what **will** change, changes nothing | Always before apply |
| `terraform apply` | Makes the changes (asks for `yes`) | When the plan looks right |
| `terraform destroy` | Deletes everything in this state | Cleaning up labs / tearing down |

Plan symbols you will read every day:

| Symbol | Meaning |
|--------|---------|
| `+` | create |
| `~` | update in place |
| `-` | destroy |
| `-/+` | destroy and re-create (replace) |
| `<=` | read (data source) |

---

## 8. Project files you will see everywhere

A typical Terraform folder:

```text
terraform-aws-lab/
├── providers.tf        # which provider + version + region
├── main.tf             # the resources (EC2, S3, VPC...)
├── variables.tf        # variable declarations (name, type, default)
├── terraform.tfvars    # actual values for the variables
├── outputs.tf          # values to print after apply (IP, bucket name)
├── .terraform/         # downloaded providers (created by init, do not commit)
├── .terraform.lock.hcl # exact provider versions (DO commit)
└── terraform.tfstate   # state (local backend only, do NOT commit)
```

| File | Purpose | Commit to Git? |
|------|---------|----------------|
| `main.tf` | Resources | ✅ Yes |
| `providers.tf` | Provider config | ✅ Yes |
| `variables.tf` | Variable definitions | ✅ Yes |
| `terraform.tfvars` | Variable values | ⚠️ Only if no secrets |
| `outputs.tf` | Outputs | ✅ Yes |
| `.terraform.lock.hcl` | Provider version lock | ✅ Yes |
| `.terraform/` | Plugin cache | ❌ No |
| `terraform.tfstate*` | State | ❌ No |

> Terraform reads **all `.tf` files in the folder together**. The file names are a convention for humans, not a rule.

Recommended `.gitignore`:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
crash.log
# Remove the next line if your tfvars has no secrets and you want it in Git
*.tfvars
override.tf
override.tf.json
*_override.tf
*_override.tf.json
.terraformrc
terraform.rc
```

---

## 9. HCL (the Terraform language) in 2 minutes

```hcl
<BLOCK TYPE> "<LABEL 1>" "<LABEL 2>" {
  argument = value
}
```

```hcl
# A resource: type "aws_s3_bucket", local name "notes"
resource "aws_s3_bucket" "notes" {
  bucket = "my-tf-notes-12345"   # argument = value

  tags = {                          # a map
    Env = "dev"
  }
}
```

Main block types (each gets its own day later):

| Block | Use |
|-------|-----|
| `terraform {}` | Terraform settings, required providers, backend |
| `provider "aws" {}` | Configure a provider (region, profile) |
| `resource "type" "name" {}` | Create/manage something |
| `data "type" "name" {}` | Read something that already exists |
| `variable "name" {}` | Input |
| `output "name" {}` | Output |
| `locals {}` | Local helper values |
| `module "name" {}` | Use a reusable module |

Referencing things: `aws_s3_bucket.notes.id`, `var.region`, `data.aws_ami.ubuntu.id`, `local.common_tags`.

---

## 10. Setup: install Terraform

Pick your OS. Then check with `terraform -version`.

### Windows

```powershell
# Option A: winget
winget install HashiCorp.Terraform

# Option B: Chocolatey
choco install terraform
```

Option C (manual): download the zip from the official install page (developer.hashicorp.com/terraform/install), unzip `terraform.exe` to e.g. `C:\terraform`, and add that folder to the **PATH** environment variable.

### macOS

```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

### Ubuntu / Debian (also WSL)

```bash
sudo apt-get update && sudo apt-get install -y gnupg software-properties-common curl
wget -O- https://apt.releases.hashicorp.com/gpg | \
  gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update && sudo apt-get install -y terraform
```

### Amazon Linux / RHEL

```bash
sudo yum install -y yum-utils
sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo
sudo yum -y install terraform
```

### Verify

```bash
terraform -version
terraform -help
terraform -install-autocomplete   # optional: tab completion for bash/zsh
```

### Editor

- **VS Code** + the official **HashiCorp Terraform** extension (syntax highlighting, autocomplete, format on save).

---

## 11. Setup: AWS CLI and an IAM user for Terraform

Terraform needs AWS credentials to call AWS APIs. We will **not** use the root account.

```mermaid
flowchart LR
    R[AWS root account<br/>only for billing/admin] --> U[IAM user: terraform-user<br/>access key + secret]
    U --> C[aws configure<br/>~/.aws/credentials]
    C --> T[Terraform AWS provider<br/>reads the credentials]
    T --> AWS[AWS APIs]
```

### Step 1: AWS account

- Create an AWS account (Free Tier) if you do not have one.
- Turn on **MFA** for the root user.
- Create a **billing alarm / budget** (for example USD 5) so labs never surprise you.

### Step 2: Install AWS CLI v2

```bash
# Linux (x86_64)
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# macOS
brew install awscli

# Windows
winget install Amazon.AWSCLI    # or download the MSI from the AWS docs
```

```bash
aws --version     # should show aws-cli/2.x
```

### Step 3: Create an IAM user for Terraform

In the AWS console: **IAM → Users → Create user**

1. User name: `terraform-user`
2. Do **not** give console access (it only needs programmatic access).
3. Permissions: **Attach policies directly**
   - For learning: `AdministratorAccess` (simple, but only in your personal lab account).
   - Better practice: only what you need, e.g. `AmazonEC2FullAccess`, `AmazonS3FullAccess`, `AmazonVPCFullAccess`, `IAMFullAccess`.
4. Create the user → open it → **Security credentials → Create access key → Command Line Interface (CLI)**.
5. Copy the **Access key ID** and **Secret access key** (the secret is shown only once).

> ⚠️ Never paste access keys into `.tf` files or commit them to GitHub. Bots scan GitHub for leaked keys within minutes.

### Step 4: Configure the AWS CLI

```bash
aws configure --profile terraform
# AWS Access Key ID [None]: AKIA................
# AWS Secret Access Key [None]: ****************************
# Default region name [None]: ap-south-1
# Default output format [None]: json
```

This writes two files:

```text
~/.aws/credentials   # keys
~/.aws/config        # region, output
```

Test it:

```bash
aws sts get-caller-identity --profile terraform
```

You should see your account ID and `arn:aws:iam::<account-id>:user/terraform-user`.

### How Terraform finds credentials (in this order, simplified)

1. Values in the `provider "aws"` block (avoid hard-coding keys)
2. Environment variables `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_PROFILE`
3. Shared files `~/.aws/credentials` and `~/.aws/config` (what we just set up)
4. IAM role (on EC2 / in CI, the best option in real companies)

---

## 12. Your first Terraform run: hello S3

Create a folder `day0-hello` with these files.

**providers.tf**

```hcl
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.region
  profile = "terraform"
}
```

**variables.tf**

```hcl
variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
}
```

**terraform.tfvars**

```hcl
bucket_name = "my-tf-day0-change-me-12345"
```

**main.tf**

```hcl
resource "aws_s3_bucket" "day0" {
  bucket = var.bucket_name

  tags = {
    Project = "terraform-learning"
    Day     = "0"
  }
}
```

**outputs.tf**

```hcl
output "bucket_arn" {
  value = aws_s3_bucket.day0.arn
}
```

Run it:

```bash
terraform init        # downloads the AWS provider
terraform fmt         # tidy code
terraform validate    # check syntax
terraform plan        # expect: Plan: 1 to add, 0 to change, 0 to destroy.
terraform apply       # type yes
terraform output      # see bucket_arn
terraform destroy     # clean up, type yes
```

What you should notice:

- After `init`: a `.terraform/` folder and `.terraform.lock.hcl` appear.
- After `apply`: a `terraform.tfstate` file appears (open it and look, but do not edit it).
- After `destroy`: the bucket is gone and the state is almost empty.

> S3 bucket names are global across all AWS accounts, so change the name if you get `BucketAlreadyExists`.

---

## 13. Day-wise learning plan

Each day gets its own file in this folder (`day-N-<topic>.md`).

| Day | Topic | What you will learn | Roadmap item |
|-----|-------|---------------------|--------------|
| **0** | Introduction & setup | What/why Terraform, IaC, vs Ansible, architecture, install, AWS CLI, IAM user, first S3 bucket | |
| **1** | Workflow deep dive | `init`, `fmt`, `validate`, `plan`, `apply`, `destroy`, `-auto-approve`, `-var`, `-out` plan files | Workflow |
| **2** | Providers & resources | Provider block, versions and lock file, multiple regions with `alias`, create EC2 + Security Group | Providers, resources |
| **3** | Variables, outputs, locals, data blocks | Types, defaults, tfvars, precedence, `data "aws_ami"`, `locals` | Variables, outputs, data blocks |
| **4** | Reading plan output | `+ create`, `~ update`, `- destroy`, `-/+ replace`, "known after apply" | Reading plan output |
| **5** | State basics | What is in state, local state, `terraform state list/show/mv/rm`, drift and `plan -refresh-only` | State |
| **6** | Remote backend | S3 backend, state locking (S3 lockfile vs DynamoDB), `force-unlock`, migrating state | State, locking |
| **7** | Import | `terraform import` and `import {}` blocks, `terraform state show` | Import, state show |
| **8** | Modules | Write a module, call it, Registry modules (VPC), inputs/outputs | Modules |
| **9** | Workspaces | `terraform workspace new/select/list`, dev/prod with one codebase, workspaces vs folders | Workspaces |
| **10** | Meta-arguments | `count` vs `for_each`, `depends_on`, implicit vs explicit dependencies | count vs for_each, depends_on |
| **11** | Lifecycle rules | `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by` | Lifecycle |
| **12** | Provisioners | `file`, `local-exec`, `remote-exec`, `null_resource` / `terraform_data`, why they are a last resort | Provisioners, null_resource |
| **13** | Taint and replace | Old `terraform taint` vs `terraform apply -replace=ADDRESS` | taint (and replace) |
| **14** | Sensitive values | `sensitive = true`, secrets in state, env vars, AWS Secrets Manager / SSM, `.gitignore` | Sensitive values |
| **15** | Mini project + interview revision | VPC + subnet + EC2 + S3 backend in modules, top Terraform interview questions | All |

```mermaid
flowchart LR
    D0[Day 0<br/>Intro & setup] --> D1[Day 1-4<br/>Basics & plan]
    D1 --> D5[Day 5-7<br/>State, backend, import]
    D5 --> D8[Day 8-9<br/>Modules, workspaces]
    D8 --> D10[Day 10-14<br/>Meta-args, lifecycle,<br/>provisioners, secrets]
    D10 --> D15[Day 15<br/>Project + interview prep]
```

---

## 14. Interview questions for Day 0

<details>
<summary><b>1. What is Terraform?</b></summary>

An open-source Infrastructure as Code tool by HashiCorp. You describe infrastructure in HCL files and Terraform creates, updates and deletes it through provider APIs. It is declarative and keeps track of real resources in a state file.
</details>

<details>
<summary><b>2. What is IaC and why use it?</b></summary>

Managing infrastructure through code instead of manual steps. It gives repeatability, version control, code review, speed, fewer human errors and easy teardown.
</details>

<details>
<summary><b>3. Declarative vs procedural?</b></summary>

Declarative (Terraform): you say *what* the end state should be; the tool figures out how. Procedural (shell scripts, mostly Ansible): you say *how*, step by step, in order.
</details>

<details>
<summary><b>4. Terraform vs Ansible?</b></summary>

Terraform provisions infrastructure (API based, has state, declarative). Ansible configures servers (SSH based, agentless, no state file, YAML playbooks). They are often used together: Terraform builds, Ansible configures.
</details>

<details>
<summary><b>5. What is a provider?</b></summary>

A plugin that lets Terraform talk to a platform's API (AWS, Azure, Kubernetes...). Downloaded by `terraform init` from the Terraform Registry.
</details>

<details>
<summary><b>6. What is the state file and why is it important?</b></summary>

`terraform.tfstate` is a JSON file mapping your code to real resource IDs. Terraform compares code with state to decide what to change. It can contain secrets, so keep it out of Git and store it in a remote backend like S3 with locking for teams.
</details>

<details>
<summary><b>7. What does terraform init do?</b></summary>

Initializes the working directory: downloads providers and modules, configures the backend, and creates `.terraform/` and `.terraform.lock.hcl`.
</details>

<details>
<summary><b>8. Difference between terraform plan and apply?</b></summary>

`plan` is a dry run that only shows proposed changes. `apply` actually makes them (and runs a plan first unless you pass a saved plan file).
</details>

<details>
<summary><b>9. What is .terraform.lock.hcl?</b></summary>

The dependency lock file that pins exact provider versions and checksums so everyone on the team uses the same provider version. It should be committed to Git.
</details>

<details>
<summary><b>10. How does Terraform authenticate to AWS?</b></summary>

Through the AWS provider's credential chain: provider arguments, environment variables, shared credentials/config files (`aws configure`), or an IAM role (best for EC2/CI). Never hard-code keys in `.tf` files.
</details>

---

## 15. Day 0 checklist

- [ ] I can explain Terraform in one sentence
- [ ] I can explain IaC and 3 benefits
- [ ] I can explain Terraform vs Ansible with an example
- [ ] I can draw the architecture: CLI → Core → Providers → Cloud API, plus State/Backend
- [ ] I know what `main.tf`, `providers.tf`, `variables.tf`, `terraform.tfvars`, `outputs.tf` are for
- [ ] Terraform installed (`terraform -version` works)
- [ ] AWS CLI v2 installed (`aws --version` works)
- [ ] IAM user `terraform-user` created with access key
- [ ] `aws sts get-caller-identity --profile terraform` works
- [ ] Ran init → plan → apply → destroy on the S3 example
- [ ] Added a `.gitignore` that excludes state files and `.terraform/`

---

**Next:** [Day 1: Terraform workflow deep dive](day-1-workflow.md) *(coming next)*
