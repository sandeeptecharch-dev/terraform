# Shared settings. The "key" is set in providers.tf, so one backend.hcl
# can be reused by many projects. Replace 123456789012 with YOUR account id.
bucket       = "tfstate-123456789012-ap-south-1"
region       = "ap-south-1"
profile      = "terraform"
encrypt      = true
use_lockfile = true
