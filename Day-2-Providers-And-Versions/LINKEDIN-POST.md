# LinkedIn post: Day 2

Attach: `images/day-2-providers-and-versions.png`

---

Day 2 of learning Terraform on AWS: Providers & Versions 🔌

Yesterday's code can break today if you don't pin your provider. The AWS provider ships new versions almost every week.

What I practised today:

1️⃣ Pin versions: `~> 6.0` allows 6.x but never 7.0. `>= 6.0` is risky.
2️⃣ Lock file: `.terraform.lock.hcl` locks the exact build + checksums. Commit it. Upgrade on purpose with `terraform init -upgrade`.
3️⃣ Many regions in one project: default provider for Mumbai, an `alias` for us-east-1, and the new AWS provider v6 `region` argument for Singapore.
4️⃣ `default_tags`: every resource gets Project / Owner / Environment tags automatically. Resource tags override defaults.
5️⃣ Two providers together: `aws` + `random`.

Biggest lesson: commit the lock file, never commit `.terraform/`.

All code + step-by-step README (free tier, ₹0):
👉 https://github.com/sandeeptecharch-dev/terraform/tree/main/Day-2-Providers-And-Versions

Day 1 (workflow and reading plan output) is in the same repo.

#Terraform #AWS #DevOps #InfrastructureAsCode #LearningInPublic #CloudComputing
