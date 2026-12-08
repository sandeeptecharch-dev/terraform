# STEP 04: locals = helper values you calculate once and reuse.
# Variables come from OUTSIDE (user). Locals are computed INSIDE the code.

locals {
  name_prefix = "${var.project}-${var.environment}" # string interpolation

  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
