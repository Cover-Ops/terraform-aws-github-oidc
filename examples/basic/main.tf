# Acme's web repository deploys its static site to S3 from the main branch, and nothing else.
locals {
  project     = "acme"
  environment = "production"
  owner       = "platform@acme.example"
}

provider "aws" {
  region = "ap-south-1"

  default_tags {
    tags = {
      Project     = local.project
      Environment = local.environment
      Owner       = local.owner
      CostCentre  = "engineering"
      ManagedBy   = "terraform"
    }
  }
}

module "github_oidc" {
  source = "../.."
  # After publishing: source = "github.com/Cover-Ops/terraform-aws-github-oidc?ref=v0.1.0"

  project         = local.project
  environment     = local.environment
  owner           = local.owner
  github_repo     = "acme/web"
  github_branches = ["main"]

  # Only what the deploy needs: write the site's files.
  inline_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["s3:ListBucket"], Resource = "arn:aws:s3:::acme-web-site" },
      { Effect = "Allow", Action = ["s3:PutObject", "s3:DeleteObject"], Resource = "arn:aws:s3:::acme-web-site/*" },
    ]
  })
}

output "role_arn" {
  value = module.github_oidc.role_arn
}
