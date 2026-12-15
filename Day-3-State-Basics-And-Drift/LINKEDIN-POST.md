# LinkedIn post: Day 3

Attach: `images/day-3-state-basics-and-drift.png`

---

Day 3 of learning Terraform on AWS: State & Drift 🧠

Terraform doesn't "look at AWS" to know what it built. It remembers, in a state file. Today I learned why that file matters so much.

What I practised:

1️⃣ Every plan compares 3 things: code (what I want), state (what Terraform thinks exists) and AWS (what really exists).
2️⃣ Moved the state file away → `plan` wanted to create everything again. Lost state = duplicates and orphans.
3️⃣ State commands: `state list`, `state show`, `state rm`, `import`.
4️⃣ Renamed a resource with a `moved {}` block: 0 to add, 0 to destroy. No data lost.
5️⃣ Created drift on purpose (changed things from the AWS CLI), caught it with `terraform plan -refresh-only`, and fixed it with `apply`.

Biggest lesson: never commit, hand-edit or delete the state file. And check for drift before every apply.

All code + step-by-step README (free tier, ₹0):
👉 https://github.com/sandeeptecharch-dev/terraform/tree/main/Day-3-State-Basics-And-Drift

Day 1 and Day 2 are in the same repo.

#Terraform #AWS #DevOps #InfrastructureAsCode #LearningInPublic #CloudComputing
