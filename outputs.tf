output "tags" {
  description = "The mandatory tags. Pass them to your provider's default_tags so everything you build carries them."
  value       = local.tags
}

output "role_arn" {
  description = "The deploy role. Put it in the workflow's aws-actions/configure-aws-credentials step as role-to-assume."
  value       = aws_iam_role.deploy.arn
}

output "oidc_provider_arn" {
  description = "The account's GitHub OIDC provider (created here or found)."
  value       = local.oidc_provider_arn
}

output "allowed_subjects" {
  description = "The exact GitHub subject claims the role trusts."
  value       = local.subjects
}
