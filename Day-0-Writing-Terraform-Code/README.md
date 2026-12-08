# Terraform Day 1: Writing Terraform Code Step by Step

> Goal: go from an **empty folder** to a **working web server in your own VPC**, writing every line yourself and knowing **why** each line is there.
>
> Prerequisite: [Day 0](../day-0-introduction-and-setup.md) done (Terraform installed, AWS CLI profile `terraform` working).

---

## What you will build

| Step | Folder | You learn | Creates in AWS |
|------|--------|-----------|----------------|
| 01 | [`step-01-provider`](step-01-provider/) | `terraform {}` and `provider {}` blocks, `init` | nothing |
| 02 | [`step-02-first-resource`](step-02-first-resource/) | `resource` block, plan/apply/destroy, state file | 1 S3 bucket |
| 03 | [`step-03-variables`](step-03-variables/) | variables, types, `terraform.tfvars`, references, conditionals | S3 bucket + versioning |
| 04 | [`step-04-outputs-locals`](step-04-outputs-locals/) | outputs, locals, interpolation | S3 bucket |
| 05 | [`step-05-data-sources`](step-05-data-sources/) | `data` blocks (read existing things) | nothing |
| 06 | [`step-06-ec2-web-server`](step-06-ec2-web-server/) | security group, EC2, `user_data`, implicit dependencies | SG + EC2 running nginx |
| 07 | [`step-07-mini-project-vpc-ec2`](step-07-mini-project-vpc-ec2/) | full project in many files, `depends_on`, `templatefile()` | VPC, subnet, IGW, route table, SG, EC2 |

Every folder is **independent**: `cd` into it and run the commands. **Always `terraform destroy` before moving to the next step** (keeps your bill at ~0).

---

## Part A: How to think before writing any Terraform code

Ask these 5 questions every time. This is the real "how to write Terraform":

```mermaid
flowchart TD
    Q1["1. Which cloud/provider?<br/>→ terraform{} + provider{}"] --> Q2
    Q2["2. What do I want to create?<br/>→ resource blocks"] --> Q3
    Q3["3. Which settings are required?<br/>→ read Registry docs: Argument Reference"] --> Q4
    Q4["4. What already exists that I need?<br/>→ data blocks (AMI, default VPC)"] --> Q5
    Q5["5. What should change per environment?<br/>→ variables; what do I want to see? → outputs"]
```

Example: *"I want a web server on AWS."*

1. Provider: `aws`
2. Resources: `aws_security_group`, `aws_instance`
3. Required for `aws_instance`: `ami`, `instance_type` (from the docs)
4. Already exists: the AMI image, the default VPC → `data "aws_ami"`, `data "aws_vpc"`
5. Changes per env: `instance_type`, `region` → variables. Want to see: the public IP → output.

---

## Part B: HCL syntax in one page

### Blocks and arguments

```hcl
# BLOCK_TYPE  "LABEL_1"         "LABEL_2"
resource      "aws_s3_bucket"   "photos" {      # block starts with {
  bucket = "my-photos-123"                       # argument:  name = value
  tags = {                                       # argument whose value is a map
    Env = "dev"
  }
  versioning_configuration {                     # nested block (no "=")
    status = "Enabled"
  }
}                                                # block ends with }
```

> **Rule to remember:** `name = { }` is an **argument with a map value**. `name { }` (no `=`) is a **nested block**. The docs tell you which one to use.

### Value types

| Type | Example |
|------|---------|
| `string` | `"ap-south-1"` |
| `number` | `2`, `0.5` |
| `bool` | `true`, `false` |
| `list(string)` | `["a", "b"]` (ordered, access with `[0]`) |
| `map(string)` | `{ Env = "dev", Team = "devops" }` |
| `object({...})` | `{ name = "web", size = 8 }` (mixed types) |

### References (how resources talk to each other)

| You want | Write |
|----------|-------|
| A variable | `var.region` |
| A local | `local.name_prefix` |
| A resource attribute | `aws_s3_bucket.photos.arn` → `<TYPE>.<NAME>.<ATTRIBUTE>` |
| A data source attribute | `data.aws_ami.al2023.id` |
| Current folder path | `path.module` |

### Expressions

```hcl
name   = "${var.project}-${var.environment}"          # interpolation  -> "tfday1-dev"
status = var.enable ? "Enabled" : "Suspended"         # condition ? true : false
tags   = merge(local.common_tags, { Name = "web" })   # function call
az     = data.aws_availability_zones.available.names[0] # list index
```

### Comments

```hcl
# single line (preferred)
// single line
/* multi
   line */
```

### Try expressions live

```bash
terraform console
> "${"tf"}-${"day1"}"
> merge({a = 1}, {b = 2})
> upper("hello")
> length(["a", "b", "c"])
> exit
```

---

## Part C: How to read the Terraform Registry docs (the most important skill)

Nobody memorises resource arguments. Engineers read the docs every day.

1. Open **registry.terraform.io → Providers → hashicorp/aws → Documentation**.
2. Search the resource, e.g. `aws_instance`.
3. Every resource page has 3 parts:

| Section | Tells you | Use it for |
|---------|-----------|------------|
| **Example Usage** | Working code | Copy as a starting point |
| **Argument Reference** | What you can **set** (marked *Required* / *Optional*) | Writing the block |
| **Attribute Reference** | What you can **read** after creation (`id`, `arn`, `public_ip`) | References and outputs |

> Arguments go **in**, attributes come **out**. `aws_instance.web.public_ip` works because `public_ip` is listed under Attribute Reference.

---

## Step 01: The provider (creates nothing)

**File:** [`step-01-provider/providers.tf`](step-01-provider/providers.tf)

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
  region  = "ap-south-1"
  profile = "terraform"
}
```

| Line | Meaning |
|------|---------|
| `terraform { ... }` | Settings for Terraform itself |
| `required_version = ">= 1.6.0"` | Refuse to run on an older Terraform CLI |
| `required_providers { aws = {...} }` | "This project needs the AWS plugin" |
| `source = "hashicorp/aws"` | Where to download it from (Terraform Registry) |
| `version = "~> 6.0"` | Any 6.x, never 7.0 (`~>` = "pessimistic" operator, allows only the rightmost number to grow) |
| `provider "aws" { ... }` | How to connect: which region, which credentials |
| `profile = "terraform"` | Use keys from `aws configure --profile terraform` |

**Run:**

```bash
cd step-01-provider
terraform init
```

**Observe:**

- `Installing hashicorp/aws v6.x.x...` then `Terraform has been successfully initialized!`
- New folder `.terraform/` (the downloaded plugin, ~500 MB, never commit)
- New file `.terraform.lock.hcl` (exact version + checksums, **do** commit)

```bash
terraform version        # shows CLI + provider version
terraform providers      # shows provider requirements
terraform plan           # "No changes." because there are no resources
```

**Version constraint cheat sheet:**

| Constraint | Allows |
|------------|--------|
| `= 6.2.0` | exactly 6.2.0 |
| `>= 6.0` | 6.0 and anything newer (even 7, 8...) |
| `~> 6.0` | 6.0 up to < 7.0 |
| `~> 6.2.1` | 6.2.1 up to < 6.3.0 |

---

## Step 02: Your first resource

**Files:** [`providers.tf`](step-02-first-resource/providers.tf) (same as step 01), [`main.tf`](step-02-first-resource/main.tf)

```hcl
resource "aws_s3_bucket" "my_first_bucket" {
  bucket = "change-me-tf-day1-step02-12345"

  tags = {
    Name    = "my-first-bucket"
    Project = "terraform-day1"
  }
}
```

| Part | Meaning |
|------|---------|
| `resource` | "Create and manage this" |
| `"aws_s3_bucket"` | Resource **type**. Prefix `aws_` = which provider handles it |
| `"my_first_bucket"` | **Local name**, only used inside Terraform code. Not the AWS name |
| `bucket = "..."` | The real AWS bucket name (must be globally unique) |
| `tags = {...}` | Map of AWS tags |
| Address | `aws_s3_bucket.my_first_bucket` |

**Run:**

```bash
cd ../step-02-first-resource
# edit main.tf: change the bucket name to something unique
terraform init
terraform fmt          # fixes spacing/alignment
terraform validate     # "Success! The configuration is valid."
terraform plan
```

**Read the plan:**

```text
  # aws_s3_bucket.my_first_bucket will be created
  + resource "aws_s3_bucket" "my_first_bucket" {
      + arn    = (known after apply)
      + bucket = "change-me-tf-day1-step02-12345"
      + id     = (known after apply)
      ...
    }

Plan: 1 to add, 0 to change, 0 to destroy.
```

- `+` = will be created
- `(known after apply)` = AWS decides this value (ARN, ID), so Terraform cannot know yet

```bash
terraform apply        # review, type: yes
```

**Observe the state:**

```bash
ls                                   # terraform.tfstate appeared
terraform state list                 # aws_s3_bucket.my_first_bucket
terraform state show aws_s3_bucket.my_first_bucket
aws s3 ls --profile terraform        # the bucket exists in AWS
```

**Experiment: change something.** Add `Owner = "me"` to tags, then:

```bash
terraform plan    # ~ update in-place: only the tag changes
terraform apply
```

**Experiment: change the bucket name**, then `terraform plan`: you will see `-/+ ... must be replaced` (S3 names cannot be renamed, so Terraform deletes and re-creates). This is why you **always read the plan**.

**Clean up:**

```bash
terraform destroy      # type: yes   ->  "- destroy"
```

---

## Step 03: Variables and tfvars

Hard-coded values (like the bucket name in step 02) make code impossible to reuse. **Variables** fix that.

**Files:** [`providers.tf`](step-03-variables/providers.tf), [`variables.tf`](step-03-variables/variables.tf), [`terraform.tfvars`](step-03-variables/terraform.tfvars), [`main.tf`](step-03-variables/main.tf)

### 1. Declare (variables.tf)

```hcl
variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
  # no default -> value is REQUIRED
}

variable "environment" {
  type    = string
  default = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}
```

| Argument | Purpose |
|----------|---------|
| `description` | Documentation (shows in prompts and docs) |
| `type` | `string`, `number`, `bool`, `list(...)`, `map(...)`, `object({...})` |
| `default` | Used when nobody gives a value. No default = required |
| `validation` | Your own rule, fails early with a clear message |
| `sensitive = true` | Hide value in plan/output (Day 14) |

The provider now uses variables too: `region = var.region`, `profile = var.aws_profile`.

### 2. Give values (terraform.tfvars)

```hcl
bucket_name       = "change-me-tf-day1-step03-12345"
environment       = "dev"
enable_versioning = true
extra_tags = {
  Owner = "devops-learner"
}
```

### 3. Use them (main.tf)

```hcl
resource "aws_s3_bucket" "app" {
  bucket = var.bucket_name
  tags   = merge({ Name = var.bucket_name, Environment = var.environment }, var.extra_tags)
}

resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id                     # reference to the bucket above
  versioning_configuration {
    status = var.enable_versioning ? "Enabled" : "Suspended"
  }
}
```

- `aws_s3_bucket.app.id` is a **reference**. Because of it Terraform knows: *create the bucket first, then versioning*. You never write the order yourself. This is called an **implicit dependency**.

### Ways to pass variable values (lowest → highest priority)

| Priority | Method | Example |
|----------|--------|---------|
| 1 (lowest) | `default` in variable block | `default = "dev"` |
| 2 | Environment variable | `export TF_VAR_environment=staging` |
| 3 | `terraform.tfvars` (auto-loaded) | `environment = "dev"` |
| 4 | `*.auto.tfvars` (auto-loaded) | `dev.auto.tfvars` |
| 5 (highest) | `-var-file` / `-var` on the command line | `-var="environment=prod"` |

If a required variable has no value anywhere, Terraform **asks you** interactively.

**Run:**

```bash
cd ../step-03-variables
# edit terraform.tfvars: unique bucket_name
terraform init
terraform plan                                  # 2 to add
terraform plan -var="environment=test"          # validation error! (try it)
terraform plan -var="enable_versioning=false"   # status = "Suspended"
terraform apply
terraform destroy
```

---

## Step 04: Outputs and locals

**Files:** [`variables.tf`](step-04-outputs-locals/variables.tf), [`locals.tf`](step-04-outputs-locals/locals.tf), [`main.tf`](step-04-outputs-locals/main.tf), [`outputs.tf`](step-04-outputs-locals/outputs.tf)

### locals: values you calculate once and reuse

```hcl
locals {
  name_prefix = "${var.project}-${var.environment}"   # "tfday1-dev"
  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
```

| | Variable | Local |
|--|----------|-------|
| Set by | The **user** (tfvars, -var) | The **code** |
| Read with | `var.x` | `local.x` (note: `locals` block, `local.` reference) |
| Use for | Things that change per environment | Repeated values, combined names, common tags |

### outputs: values printed after apply

```hcl
output "bucket_name" {
  description = "Final bucket name (with random suffix)"
  value       = aws_s3_bucket.logs.bucket
}
```

The bucket uses `bucket_prefix` instead of `bucket`, so AWS adds a random suffix and you never hit a name clash.

**Run:**

```bash
cd ../step-04-outputs-locals
terraform init
terraform apply
terraform output                    # all outputs
terraform output bucket_name        # one output
terraform output -raw bucket_name   # no quotes (good for scripts)
terraform output -json              # for tools/CI
terraform destroy
```

Outputs are also how a **module** passes values back to its caller (Day 8).

---

## Step 05: Data sources (read, don't create)

**File:** [`step-05-data-sources/main.tf`](step-05-data-sources/main.tf)

```hcl
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}
```

| | `resource` | `data` |
|--|------------|--------|
| Does | Creates/updates/deletes | Only **reads** |
| Reference | `aws_vpc.main.id` | `data.aws_vpc.default.id` |
| Example | Create a new VPC | Find the default VPC, latest AMI, my account ID |
| Plan symbol | `+ ~ -` | `<= read` (when it has to wait for something) |

Why look up the AMI instead of pasting `ami-0abc123...`? AMI IDs are **different in every region** and **change every few weeks** with security patches. A data source always finds the current one.

Data sources in this step:

| Data source | Gives you |
|-------------|-----------|
| `aws_caller_identity` | account ID, ARN of who is running Terraform |
| `aws_region` | current region |
| `aws_availability_zones` | list of AZs (`ap-south-1a`, `1b`, `1c`) |
| `aws_vpc` (`default = true`) | the default VPC ID and CIDR |
| `aws_ami` | latest Amazon Linux 2023 image ID |

**Run:**

```bash
cd ../step-05-data-sources
terraform init
terraform apply      # "0 to add" but outputs are filled in. Type yes.
terraform output
terraform destroy    # nothing to delete; cleans the state
```

---

## Step 06: A web server (EC2 + security group)

Now real infrastructure that you can open in a browser.

**Files:** [`variables.tf`](step-06-ec2-web-server/variables.tf), [`data.tf`](step-06-ec2-web-server/data.tf), [`main.tf`](step-06-ec2-web-server/main.tf), [`user_data.sh`](step-06-ec2-web-server/user_data.sh), [`outputs.tf`](step-06-ec2-web-server/outputs.tf)

### How the pieces connect

```mermaid
flowchart LR
    VPC["data.aws_vpc.default"] --> SG["aws_security_group.web"]
    SG --> R1["ingress rule: HTTP 80"]
    SG --> R2["ingress rule: SSH 22"]
    SG --> R3["egress rule: all"]
    AMI["data.aws_ami.al2023"] --> EC2["aws_instance.web"]
    SG --> EC2
    EC2 --> OUT["output website_url"]
```

Every arrow is a **reference** in the code. Terraform builds this graph and creates things in the right order, in parallel where it can.

### Writing it, in the order you would think

**1) Firewall first** (`aws_security_group`): needs a VPC → `vpc_id = data.aws_vpc.default.id`.

**2) Rules**: one resource each (`aws_vpc_security_group_ingress_rule` / `..._egress_rule`), all pointing at `aws_security_group.web.id`. Port 80 for the website, 22 for SSH, all outbound so the server can download nginx.

**3) The server:**

```hcl
resource "aws_instance" "web" {
  ami                         = data.aws_ami.al2023.id        # from data source
  instance_type               = var.instance_type             # from variable
  vpc_security_group_ids      = [aws_security_group.web.id]   # LIST of SG IDs
  associate_public_ip_address = true
  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true
  tags = { Name = "tf-day1-web" }
}
```

| Argument | Why |
|----------|-----|
| `ami` | Which OS image. Required |
| `instance_type` | Size. Required |
| `vpc_security_group_ids` | Attach the firewall. Note the `[ ]`: it is a list |
| `associate_public_ip_address` | So we can reach it from the internet |
| `user_data` | Shell script run once at first boot. `file()` reads it from disk |
| `user_data_replace_on_change` | Change the script → new server (otherwise nothing happens) |

**4) Outputs**: `website_url = "http://${aws_instance.web.public_ip}"`.

**Run:**

```bash
cd ../step-06-ec2-web-server
terraform init
terraform plan        # 5 to add
terraform apply
terraform output website_url
# wait ~60 seconds for nginx to install, then open the URL
curl "$(terraform output -raw website_url)"
terraform graph       # dependency graph in DOT format (paste at a Graphviz viewer)
terraform destroy     # don't forget: EC2 costs money
```

---

## Step 07: Mini project: your own VPC + web server

Same web server, but on a **network you build yourself**, split into files the way real repos are organised.

**Folder:**

```text
step-07-mini-project-vpc-ec2/
├── providers.tf         # terraform{} + provider{}
├── variables.tf         # all inputs
├── terraform.tfvars     # values
├── locals.tf            # name + common tags
├── data.tf              # AZs, AMI
├── network.tf           # VPC, IGW, subnet, route table, association
├── security.tf          # security group + rules
├── compute.tf           # EC2
├── outputs.tf
└── templates/
    └── user_data.sh.tftpl
```

> Terraform loads **all `.tf` files in the folder** as one configuration. Splitting is just for humans.

### Architecture

```mermaid
flowchart TB
    INET((Internet)) <--> IGW[aws_internet_gateway.igw]
    subgraph VPC["aws_vpc.main 10.10.0.0/16"]
        IGW
        RT["aws_route_table.public<br/>0.0.0.0/0 → IGW"]
        subgraph SUB["aws_subnet.public 10.10.1.0/24 (AZ a)"]
            EC2["aws_instance.web<br/>nginx<br/>SG: 80, 22"]
        end
        RT -. aws_route_table_association .- SUB
    end
```

### Build order Terraform works out

```mermaid
flowchart LR
    V[aws_vpc.main] --> I[aws_internet_gateway]
    V --> S[aws_subnet.public]
    V --> SG[aws_security_group.web]
    I --> RT[aws_route_table.public]
    RT --> A[aws_route_table_association]
    S --> A
    S --> E[aws_instance.web]
    SG --> E
    A -. depends_on .-> E
```

### New things in this step

| Code | What it teaches |
|------|-----------------|
| `cidr_block = var.vpc_cidr` | Network sizes as variables |
| `names[0]` | Index into a list from a data source |
| `route { cidr_block = "0.0.0.0/0", gateway_id = ... }` | Nested block |
| `merge(local.common_tags, { Name = "..." })` | Same tags everywhere + a unique Name |
| `templatefile("...tftpl", { project = var.project })` | Script with placeholders filled by Terraform |
| `root_block_device { encrypted = true }` | Encrypted disk |
| `depends_on = [aws_route_table_association.public]` | **Explicit dependency**: nothing in the EC2 block references the route table, but the server needs internet at boot to install nginx, so we tell Terraform to wait |

**Implicit vs explicit dependency (interview favourite):**

- **Implicit:** you reference another resource (`subnet_id = aws_subnet.public.id`) → Terraform orders it automatically. Prefer this.
- **Explicit:** `depends_on = [...]` when there is a hidden dependency that no reference shows.

**Run:**

```bash
cd ../step-07-mini-project-vpc-ec2
# optional: put your IP in terraform.tfvars -> allowed_ssh_cidr = "x.x.x.x/32"
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan        # save the plan to a file
terraform apply tfplan            # apply EXACTLY that plan, no second prompt
terraform output
curl "$(terraform output -raw website_url)"
terraform state list              # 10 resources
terraform destroy
```

**Practice tasks (do them yourself):**

1. Add a second public subnet `10.10.2.0/24` in `names[1]` and associate it with the same route table.
2. Change `environment` to `staging` in tfvars and read the plan: which resources change and why?
3. Add an output `ssh_command = "ssh ec2-user@${aws_instance.web.public_ip}"`.
4. Add an S3 bucket in a new file `storage.tf` using `bucket_prefix = "${local.name}-assets-"` and `local.common_tags`.
5. Run `terraform console` and type `aws_vpc.main.cidr_block` and `local.common_tags` (after apply).

---

## The command cheat sheet for writing code

| Command | When |
|---------|------|
| `terraform init` | New folder, new provider/module/backend |
| `terraform fmt` / `fmt -recursive` / `fmt -check` | Every time you save (VS Code can do it on save) |
| `terraform validate` | After writing, before plan |
| `terraform plan` / `plan -out=tfplan` | Always before apply |
| `terraform apply` / `apply tfplan` / `apply -auto-approve` | Create/update (auto-approve only in labs/CI) |
| `terraform output [-raw/-json] [name]` | Read outputs |
| `terraform state list` / `state show ADDR` | What Terraform manages |
| `terraform console` | Test expressions and functions |
| `terraform graph` | See dependencies |
| `terraform destroy` | Remove everything |

---

## Common errors when writing code

| Error | Cause | Fix |
|-------|-------|-----|
| `Unsupported argument` | Typo, or the argument does not exist on that resource | Check Argument Reference |
| `Missing required argument` | A *Required* argument is missing | Add it |
| `Reference to undeclared resource/variable` | Wrong name in `aws_x.name` / `var.x` | Match the block labels exactly |
| `Blocks of type "x" are not expected here` / `An argument named "x" is not expected` | Mixed up `x = {}` and `x {}` | Check whether docs say argument or block |
| `BucketAlreadyExists` | S3 name taken by someone in the world | Change name or use `bucket_prefix` |
| `Inconsistent dependency lock file` | Changed provider version | `terraform init -upgrade` |
| `No valid credential sources found` | Profile missing/wrong | `aws sts get-caller-identity --profile terraform` |
| `Error acquiring the state lock` | Another apply running, or a crashed one | Wait; last resort `terraform force-unlock ID` (Day 6) |

---

## Interview questions for Day 1

<details><summary><b>1. What is the difference between a resource and a data source?</b></summary>

A resource is created and managed by Terraform (create/update/delete). A data source only reads existing information (AMI ID, VPC ID, account ID) and never changes anything.
</details>

<details><summary><b>2. Variable vs local vs output?</b></summary>

Variable = input from outside (tfvars, -var, env). Local = value computed inside the code for reuse. Output = value exported after apply (shown in CLI, used by other modules/tools).
</details>

<details><summary><b>3. What is the order of variable precedence?</b></summary>

Lowest to highest: default → `TF_VAR_` env vars → `terraform.tfvars` → `*.auto.tfvars` (alphabetical) → `-var` / `-var-file` on the CLI (last one wins).
</details>

<details><summary><b>4. How does Terraform decide the order to create resources?</b></summary>

It builds a dependency graph from references (implicit dependencies) and `depends_on` (explicit). Independent resources are created in parallel (10 at a time by default, `-parallelism`).
</details>

<details><summary><b>5. When do you use depends_on?</b></summary>

Only for hidden dependencies Terraform cannot see from references, e.g. an instance that needs the route table association (internet access) during boot. Prefer references when possible.
</details>

<details><summary><b>6. What does ~> 6.0 mean?</b></summary>

Pessimistic constraint: allows 6.0 and newer minor versions, but not 7.0. `~> 6.2.1` allows 6.2.x patch versions only.
</details>

<details><summary><b>7. Why use a data source for the AMI instead of hard-coding it?</b></summary>

AMI IDs differ per region and change when new images are released. A data source with filters always picks the current correct image.
</details>

<details><summary><b>8. What does (known after apply) mean in a plan?</b></summary>

The value is decided by the cloud provider at creation time (ID, ARN, IP), so Terraform cannot show it during plan.
</details>

<details><summary><b>9. Does file naming (main.tf, variables.tf) matter?</b></summary>

No. Terraform reads every `.tf` file in the directory as one configuration. The names are a convention for readability.
</details>

<details><summary><b>10. What is terraform plan -out used for?</b></summary>

It saves the exact plan to a file. `terraform apply tfplan` then applies exactly what was reviewed, which is the standard pattern in CI/CD pipelines.
</details>

---

## Day 1 checklist

- [ ] I can explain every line in `step-01-provider/providers.tf`
- [ ] I can find any resource in the Registry and tell Argument vs Attribute Reference
- [ ] I know `x = {}` (argument) vs `x {}` (block)
- [ ] Step 02: created, changed (`~`), replaced (`-/+`) and destroyed a bucket
- [ ] Step 03: used variables, tfvars, `-var`, validation, a conditional
- [ ] Step 04: used locals and read outputs with `-raw` and `-json`
- [ ] Step 05: looked up AMI, VPC, AZs with data sources
- [ ] Step 06: opened my nginx page in the browser
- [ ] Step 07: built a VPC + EC2 from scratch and did the 5 practice tasks
- [ ] Destroyed everything (`aws ec2 describe-instances --profile terraform` shows none running)

---

← [Day 0: Introduction and Setup](../day-0-introduction-and-setup.md) · [Terraform home](../README.md) · Next: Day 2: Providers and resources in depth *(coming next)*
