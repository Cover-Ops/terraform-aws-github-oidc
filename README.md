# GitHub Actions OIDC deploy role for AWS

A CoverOps Marketplace kit. Long-lived AWS access keys in GitHub secrets are the most common way a startup's AWS account leaks. This kit lets GitHub Actions get **short-lived credentials** for one repository instead, and only from the branches and GitHub environments you name. The role starts with **no permissions**: you attach only what the deploy needs. Terraform ≥ 1.6 or OpenTofu ≥ 1.6, AWS provider 6.x. Apache 2.0.

> Status: **v0.1.0, tested on 2026-12-06**: applied, re-planned with no changes and destroyed on a sandbox AWS account (ap-south-1), nothing left behind. Run `terraform plan` before you apply it to your account.

## What it creates

| Resource | Why | Cost |
|---|---|---|
| IAM OIDC provider for `token.actions.githubusercontent.com` (optional) | Lets AWS trust GitHub's signed tokens; one per account | Free |
| IAM role trusted only by your repository's named branches and environments | No access keys to store, rotate or leak | Free |
| The policies you pass (`policy_arns`, `inline_policy_json`) | The deploy can do exactly that, nothing more | Free |

**Estimated monthly cost: ₹0** (estimate, at AWS list prices: IAM and STS are free).

## Mandatory tags
The kit's `tags` output is `Project`, `Environment`, `Owner`, `CostCentre`, `ManagedBy` and `Kit`. Put the same tags in your provider's `default_tags` (see the example) so everything you create carries them.

## Before you apply
- **The account already has a GitHub OIDC provider** (from another kit such as `github-terraform-pipeline`, or by hand): set `create_oidc_provider = false`, or the apply fails. IAM → Identity providers shows it.
- Decide what the deploy needs and pass only that. An S3 static site needs `s3:PutObject`/`s3:DeleteObject` on one bucket; an ECS deploy needs `ecs:UpdateService` on one service. Avoid `AdministratorAccess`.
- For an approval step, use `github_environments = ["production"]` and give that environment required reviewers in the repository's settings.

## Use

```hcl
module "github_oidc" {
  source = "github.com/Cover-Ops/terraform-aws-github-oidc?ref=v0.1.0"

  project         = "acme"
  environment     = "production"
  owner           = "platform@acme.example"
  github_repo     = "acme/web"
  github_branches = ["main"]
  policy_arns     = [aws_iam_policy.deploy.arn]
}
```

Then, in the workflow:

```yaml
permissions:
  id-token: write
  contents: read
steps:
  - uses: aws-actions/configure-aws-credentials@v4
    with:
      role-to-assume: <role_arn output>
      aws-region: ap-south-1
```

Full example: [`examples/basic`](examples/basic).

## Inputs

| Name | Description | Default |
|---|---|---|
| `project` | Short name of the product or company, used in names and the Project tag (lowercase, digits, hyphens). | required |
| `environment` | Which environment the role deploys to: production, staging or development. | required |
| `owner` | Who answers for spend on what this kit manages: a team or a person's email. Goes in the Owner tag. | required |
| `cost_centre` | Cost centre or budget line for the CostCentre tag, e.g. engineering. | `engineering` |
| `github_repo` | The GitHub repository allowed to deploy, as owner/name, e.g. acme/web. | required |
| `github_branches` | Branches whose workflows may assume the role, e.g. ["main"]. Pull requests and other branches cannot. | `["main"]` |
| `github_environments` | GitHub environments whose jobs may assume the role, e.g. ["production"]. Give the environment required reviewers in GitHub for an approval step. | `[]` |
| `create_oidc_provider` | Create the account's GitHub OIDC provider. Set false if the account already has one (only one is allowed per account). | `true` |
| `policy_arns` | Managed policy ARNs to attach to the role. Start with nothing and add only what the deploy needs. | `[]` |
| `inline_policy_json` | An inline IAM policy (JSON) for the role, e.g. from jsonencode() or aws_iam_policy_document. null adds none. | `null` |
| `permissions_boundary_arn` | Optional permissions boundary for the role: the most it can ever do, whatever is attached. | `null` |
| `max_session_hours` | Longest a deploy job's credentials last, in hours (1-12). | `1` |
| `extra_tags` | More tags to add to everything this kit creates. | `{}` |

## Outputs
`tags`, `role_arn`, `oidc_provider_arn`, `allowed_subjects`.

## Before you destroy
- If `create_oidc_provider = true`, destroy **deletes the account's GitHub OIDC provider**, and every other role that trusts it stops working. If other stacks use it, run `terraform state rm 'module.github_oidc.aws_iam_openid_connect_provider.github[0]'` first.
- Workflows using the role fail from then on: remove the step or point it at another role.

## Good to know
- The trust uses exact matches (`StringEquals`) on the subject claim: pull requests, forks, tags and other branches are refused. `allowed_subjects` shows the list.
- If your organisation customised GitHub's OIDC subject claim template, the default subjects will not match; keep the default template.
- Credentials last `max_session_hours` (1 hour by default).

## Support
Open an issue on GitHub. Want Coverops engineers to apply it for you? See the setup service on marketplace.coverops.dev.
