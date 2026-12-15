# Replace 123456789012 with YOUR account id (see step-01 output "state_bucket")
bucket       = "tfstate-123456789012-ap-south-1"
key          = "day4/app/terraform.tfstate" # path of the state file inside the bucket
region       = "ap-south-1"
profile      = "terraform"
encrypt      = true
use_lockfile = true # S3 native locking: writes day4/app/terraform.tfstate.tflock
