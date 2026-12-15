# LinkedIn post: Day 4

Attach: `images/day-4-remote-backend-s3.png`

---

Day 4 of learning Terraform on AWS: Remote Backend in S3 🔒

Until today my Terraform state lived on my laptop. That works for one person, but not for a team and not for a Jenkins pipeline.

What I practised:

1️⃣ Built a safe state bucket: versioning, encryption, all public access blocked.
2️⃣ Moved state into S3 with `backend "s3"` + a `backend.hcl` file (backend blocks can't use variables).
3️⃣ Saw locking work: one terminal held the lock, the second got "Error acquiring the state lock".
4️⃣ Cleared a stale lock with `terraform force-unlock` (only when you're sure nobody is applying!).
5️⃣ Migrated an existing local state to S3 with `terraform init -migrate-state`. Zero resources recreated.

New thing I learned: since Terraform 1.10, S3 can lock state by itself with `use_lockfile = true`. The old DynamoDB table method is deprecated.

All code + step-by-step README (free tier, ₹0):
👉 https://github.com/sandeeptecharch-dev/terraform/tree/main/Day-4-Remote-Backend-S3

Days 1 to 3 are in the same repo.

#Terraform #AWS #DevOps #InfrastructureAsCode #LearningInPublic #CloudComputing
