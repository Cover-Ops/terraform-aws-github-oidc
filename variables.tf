variable "project" {
  description = "Short name of the product or company, used in names and the Project tag (lowercase, digits, hyphens)."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.project))
    error_message = "Use 2-31 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Which environment the role deploys to: production, staging or development."
  type        = string
  validation {
    condition     = contains(["production", "staging", "development"], var.environment)
    error_message = "Use production, staging or development."
  }
}

variable "owner" {
  description = "Who answers for spend on what this kit manages: a team or a person's email. Goes in the Owner tag."
  type        = string
}

variable "cost_centre" {
  description = "Cost centre or budget line for the CostCentre tag, e.g. engineering."
  type        = string
  default     = "engineering"
}

variable "github_repo" {
  description = "The GitHub repository allowed to deploy, as owner/name, e.g. acme/web."
  type        = string
  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repo))
    error_message = "Use owner/name, e.g. acme/web."
  }
}

variable "github_branches" {
  description = "Branches whose workflows may assume the role, e.g. [\"main\"]. Pull requests and other branches cannot."
  type        = list(string)
  default     = ["main"]
}

variable "github_environments" {
  description = "GitHub environments whose jobs may assume the role, e.g. [\"production\"]. Give the environment required reviewers in GitHub for an approval step."
  type        = list(string)
  default     = []
}

variable "create_oidc_provider" {
  description = "Create the account's GitHub OIDC provider. Set false if the account already has one (only one is allowed per account)."
  type        = bool
  default     = true
}

variable "policy_arns" {
  description = "Managed policy ARNs to attach to the role. Start with nothing and add only what the deploy needs."
  type        = list(string)
  default     = []
}

variable "inline_policy_json" {
  description = "An inline IAM policy (JSON) for the role, e.g. from jsonencode() or aws_iam_policy_document. null adds none."
  type        = string
  default     = null
}

variable "permissions_boundary_arn" {
  description = "Optional permissions boundary for the role: the most it can ever do, whatever is attached."
  type        = string
  default     = null
}

variable "max_session_hours" {
  description = "Longest a deploy job's credentials last, in hours (1-12)."
  type        = number
  default     = 1
  validation {
    condition     = var.max_session_hours >= 1 && var.max_session_hours <= 12
    error_message = "Use 1 to 12 hours."
  }
}

variable "extra_tags" {
  description = "More tags to add to everything this kit creates."
  type        = map(string)
  default     = {}
}
