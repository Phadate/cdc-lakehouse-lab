# CDC Lakehouse Lab

An Azure lab environment for exploring change data capture (CDC) and lakehouse-style analytics. Terraform provisions the lab resources, GitHub Actions protects inactive deployments, and future phases will add containerized CDC services and Databricks-based analytics.

## Current architecture

- Azure resource group in `germanywestcentral`
- Azure Virtual Network and subnet for a Linux lab VM
- Network security group restricted to a configured `/32` SSH source
- Ubuntu 24.04 VM for Docker-based database and streaming services
- VM cloud-init bootstraps Docker Compose; GitHub deployment updates it through [`scripts/vm-deploy.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/vm-deploy.sh)
- Docker Compose stack with PostgreSQL, Kafka, and Debezium Kafka Connect
- Azure Data Lake Storage Gen2 account with private `staging`, `bronze`, `silver`, `gold`, and `checkpoints` containers
- Premium Azure Databricks workspace
- Remote Terraform state in a separate Azure storage account

The Terraform configuration is under [infra/](https://github.com/Phadate/cdc-lakehouse-lab/tree/main/infra).

## Infrastructure

Deploy the infrastructure from the repository root:

```bash
az login
az account set --subscription "<subscription-id>"

cd infra
terraform init
terraform plan -var "subscription_id=<subscription-id>"
terraform apply -var "subscription_id=<subscription-id>"
```

Alternatively, add `subscription_id` to a gitignored `*.tfvars` file.

Key defaults:

| Setting | Default |
|---|---|
| Location | `germanywestcentral` |
| Lab resource group | `rg-cdc-lakehouse-poland` |
| Virtual network | `10.20.0.0/16` |
| VM subnet | `10.20.0.0/24` |
| VM | `vm-cdc-lab`, `Standard_B2ms`, Ubuntu 24.04 |
| VM OS disk | 30 GB, `Standard_LRS` |
| Databricks workspace | `dbw-cdc-lab-v1` |
| Managed Databricks resource group | `rg-dbw-managed-cdc-lab-v1` |
| Storage account prefix | `stcdclake` plus a deterministic 6-character suffix |

The SSH public key is read from `~/.ssh/id_ed25519.pub` by default. Password authentication is disabled on the VM. Cloud-init performs the initial Docker setup; the deployment workflow runs [`scripts/vm-deploy.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/vm-deploy.sh) over Azure VM Run Command to check out the deployment commit, update the containers, wait for Kafka Connect, and register or update the CDC connector.

## Terraform state

Remote state is intentionally separate from disposable lab resources:

| Item | Value |
|---|---|
| State resource group | `CDC_Lakehouse_Lab` |
| State storage account | `sttfstatecdcdev001` |
| Blob container | `tfstate` |
| State key | `cdc-lakehouse-lab.terraform.tfstate` |
| Authentication | Azure AD and Azure CLI |

The state resource group is not managed or destroyed by this repository's Terraform. Add a `CanNotDelete` resource lock to protect it.

See [docs/backend.md](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docs/backend.md), [docs/authentication.md](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docs/authentication.md) and [docs/teardown.md](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docs/teardown.md).

## GitHub OIDC authentication

[.github/workflows/idle-teardown.yml](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/.github/workflows/idle-teardown.yml) authenticates to Azure using GitHub OIDC through the `cdc_lake_house` app registration. It requires these GitHub Actions secrets:

- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`

The GitHub identity needs subscription-level Contributor for lab resource operations and `Storage Blob Data Contributor` on the backend storage account. Role-assignment details and federated credential setup are documented in [docs/authentication.md](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docs/authentication.md).

## Inactive teardown lifecycle

The lab resource group has a `last-active` UTC tag:

- Terraform sets the tag when the resource group is created.
- [scripts/touch-active.sh](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/touch-active.sh) refreshes it.
- [.github/workflows/idle-teardown.yml](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/.github/workflows/idle-teardown.yml) checks activity every five minutes.
- [scripts/teardown-if-idle.sh](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/teardown-if-idle.sh) runs `terraform destroy` once idle timeout is exceeded.

The default timeout is 45 minutes. Override it for a run with:

```bash
IDLE_TIMEOUT_MINUTES=60 bash scripts/teardown-if-idle.sh
```

To keep the lab active:

```bash
bash scripts/touch-active.sh
```

The teardown script always refuses to operate on `CDC_Lakehouse_Lab`, and it destroys only disposable lab infrastructure; remote Terraform state remains intact.

## Workload status

The current Docker Compose workload is in [`docker/`](https://github.com/Phadate/cdc-lakehouse-lab/tree/main/docker): PostgreSQL with logical replication enabled, Kafka in KRaft mode, and Debezium Kafka Connect. The database initialization creates a sample `customers` table, while [`docker/scripts/register-connector.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/docker/scripts/register-connector.sh) configures the PostgreSQL CDC connector.

The ADLS Gen2 account and Azure Databricks workspace are provisioned, but lakehouse ingestion, Databricks notebooks, and bronze/silver/gold transformations remain future work.

## Development checks

```bash
cd infra
terraform fmt -recursive
terraform init -backend=false
terraform validate

cd ..
bash -n scripts/*.sh
```

Pull requests and pushes to `main` that touch [`infra/**`](https://github.com/Phadate/cdc-lakehouse-lab/tree/main/infra) are checked by [terraform-ci.yml](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/.github/workflows/terraform-ci.yml).

## Cleanup

```bash
cd infra
terraform destroy -var "subscription_id=<subscription-id>"
```
