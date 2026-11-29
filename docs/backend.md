# Terraform State Backend

## Overview

This repository uses Terraform to provision the lakehouse infrastructure. The `backend.tf` configuration determines where Terraform stores remote state, allowing infrastructure operations to be shared across machines and team members.

## State file

Terraform state records the mapping between configured resources and their real infrastructure identities. It may contain sensitive values, so it should be treated as confidential and never committed to Git.

State operations are performed through the configured backend rather than as local files. Team members should run Terraform only with credentials permitted to access the backend.

## Configuration

The backend must be initialized before Terraform can plan or apply changes:

```bash
terraform init
```

Re-run `terraform init` after changing `backend.tf`, including when switching workspaces or migrating state:

```bash
tf init -reconfigure
```

> Use `terraform init -reconfigure` instead of `terraform init -migrate-state` unless state migration is intentionally being performed.

## Recommended operations

- Run `terraform validate` before creating a plan.
- Run `terraform plan -out=tfplan` to review the proposed changes.
- Run `terraform apply tfplan` to apply only the reviewed plan.
- Use `terraform workspace` or an equivalent environment-specific key/namespace when separate environment state is required.
- Add lock, encryption, and restricted access controls to the remote backend.
- Do not edit the state file directly. Use Terraform commands or `terraform state` subcommands when an explicit state operation is necessary.

## State recovery

Before removing or replacing resources in state, create a backend-supported backup or snapshot. Common recovery and inspection commands include:

```bash
terraform state list
terraform state show <resource_address>
terraform plan
```

Use `terraform import` to connect existing infrastructure to Terraform configuration when it is not already represented in state. Verify the plan carefully after any import or state operation.
