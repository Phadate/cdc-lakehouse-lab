# Authentication and Permissions

How the idle-teardown workflow signs in to Azure and what it is allowed to do. See [teardown.md](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docs/teardown.md) for what the workflow does.

## Overview

The workflow authenticates to Azure with **OpenID Connect (OIDC)** through the app registration `cdc_lake_house`. GitHub issues a short-lived token for each run, and Azure exchanges it for an access token. No client secret is stored anywhere.

Three pieces make this work:

1. **App registration and service principal** (`cdc_lake_house`): the identity the workflow runs as.
2. **Federated credential**: tells Entra ID to trust tokens from this specific GitHub repo and branch.
3. **Azure role assignments**: define what the identity can do once signed in.

## Repo secrets

Set these under Settings → Secrets and variables → Actions:

| Secret | Value |
|---|---|
| `AZURE_CLIENT_ID` | Application (client) ID of `cdc_lake_house` |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Subscription containing the lab |

These are identifiers, not credentials, but keeping them as secrets avoids exposing your tenant details in a public repo.

The workflow also passes the subscription ID to Terraform as `TF_VAR_subscription_id`, because `terraform.tfvars` is gitignored and is not available on the runner.

## Federated credential

Added on the app registration under Certificates & secrets → Federated credentials.

| Field | Value |
|---|---|
| Name | `github-main` |
| Issuer | `https://token.actions.githubusercontent.com` |
| Subject | `repo:xxxx@53892824/cdc-lakehouse-lab@1476104474:ref:refs/heads/main` |
| Audience | `api://AzureADTokenExchange` |

**The subject must match exactly what GitHub sends.** It includes the account ID and repo ID (`@53892824`, `@1476104474`), which is longer than the commonly documented `repo:<owner>/<repo>:ref:refs/heads/main` format. The `azure/login` step prints the subject it sends in the run log, so copy it from there if it ever changes.

Scheduled and manually triggered workflows run on the default branch, so this one credential covers both the cron runs and `workflow_dispatch`. Jobs that use a GitHub `environment:` or run on pull requests send a different subject and need their own credential.

Create it with the CLI:

```bash
az ad app federated-credential create --id "<client-id>" --parameters @credential.json
```

```json
{
  "name": "github-main",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:xxxxx@53892824/cdc-lakehouse-lab@1476104474:ref:refs/heads/main",
  "audiences": ["api://AzureADTokenExchange"]
}
```

## Azure role assignments

These are Azure RBAC roles. They are separate from the "API permissions" tab on the app registration, which does not need any changes.

| Scope | Role | Why |
|---|---|---|
| Subscription | Contributor | Create and destroy `rg-cdc-lakehouse-poland`, which doesn't exist before the first apply. A role scoped to the RG would disappear whenever the RG is destroyed. |
| State storage account `sttfxxxxcdcdev001` | Storage Blob Data Contributor | Read and write the Terraform state blob using Entra ID authentication. Contributor alone does not grant blob data access. |

Do not grant the identity any extra roles on `CDC_Lakehouse_Lab` itself. Subscription-level Contributor already reaches it, which is why the teardown script refuses to run against that resource group.

If you later manage role assignments with Terraform (`azurerm_role_assignment`), the identity also needs **User Access Administrator** or **Role Based Access Control Administrator**, since Contributor cannot create role assignments.

Assign the roles with the CLI:

```bash
APP_ID="<client-id>"
SUB_ID="<subscription-id>"

az role assignment create \
  --assignee "$APP_ID" \
  --role "Contributor" \
  --scope "/subscriptions/$SUB_ID"

az role assignment create \
  --assignee "$APP_ID" \
  --role "Storage Blob Data Contributor" \
  --scope "$(az storage account show -n sttfxxxxcdcdev001 -g CDC_Lakehouse_Lab --query id -o tsv)"
```

On Windows with Git Bash, run `export MSYS_NO_PATHCONV=1` first so the `/subscriptions/...` scope isn't rewritten into a Windows path.

Verify the result:

```bash
az role assignment list --assignee "$APP_ID" --all \
  --query "[].{role:roleDefinitionName, scope:scope}" -o table

az ad app federated-credential list --id "$APP_ID" \
  --query "[].{name:name, subject:subject}" -o table
```

## Notes

- **Least privilege:** Subscription-wide Contributor is broad. It is acceptable for a lab in a dedicated or sandbox subscription. In a shared subscription, use a custom role limited to creating and deleting resource groups and the resource types the lab uses.
- **Propagation:** New federated credentials and role assignments can take a minute or two to take effect.
- **Local runs:** Running `terraform apply` from your own machine uses your `az login` identity, not this service principal.
- **Who can assign roles:** The account creating the role assignments needs Owner or User Access Administrator on the target scope.