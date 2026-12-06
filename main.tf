# CoverOps Marketplace kit: GitHub Actions OIDC deploy role.
# GitHub Actions gets short-lived AWS credentials for one repository, and only from the branches
# and environments you name: no access keys stored in GitHub. The role starts with no permissions;
# you attach only what the deploy needs. Apache 2.0.

locals {
  tags = merge(var.extra_tags, {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    CostCentre  = var.cost_centre
    ManagedBy   = "terraform"
    Kit         = "coverops/aws-github-oidc"
  })
  name     = "${var.project}-${var.environment}-github-deploy"
  oidc_url = "https://token.actions.githubusercontent.com"

  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn

  # GitHub's subject claim: which repository, branch or environment is asking.
  subjects = concat(
    [for b in var.github_branches : "repo:${var.github_repo}:ref:refs/heads/${b}"],
    [for e in var.github_environments : "repo:${var.github_repo}:environment:${e}"],
  )
}

# One per AWS account. If another stack already made it, set create_oidc_provider = false.
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_oidc_provider ? 1 : 0
  url            = local.oidc_url
  client_id_list = ["sts.amazonaws.com"]
  tags           = local.tags
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1
  url   = local.oidc_url
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    # Exact match, no wildcards: a fork, another branch or a pull request cannot assume it.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = local.subjects
    }
  }
}

resource "aws_iam_role" "deploy" {
  name                 = local.name
  description          = "GitHub Actions deploys from ${var.github_repo} (CoverOps kit aws-github-oidc)"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = var.max_session_hours * 3600
  permissions_boundary = var.permissions_boundary_arn
  tags                 = local.tags

  lifecycle {
    precondition {
      condition     = length(local.subjects) > 0
      error_message = "Name at least one branch or one environment (github_branches or github_environments)."
    }
  }
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each   = toset(var.policy_arns)
  role       = aws_iam_role.deploy.name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "inline" {
  count  = var.inline_policy_json == null ? 0 : 1
  name   = "deploy"
  role   = aws_iam_role.deploy.id
  policy = var.inline_policy_json
}
