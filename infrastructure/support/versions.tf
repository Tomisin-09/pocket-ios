terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }

  # The bucket's name holds the AWS account number, and this repo is public, so it comes from the
  # git-ignored `backend.hcl` (README, *Two files git doesn't hold*).
  backend "s3" {
    key          = "redmoon/support/terraform.tfstate"
    region       = "eu-west-2"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = "eu-west-2"

  default_tags {
    tags = {
      Project   = "red-moon"
      Service   = "support"
      ManagedBy = "terraform"
    }
  }
}
