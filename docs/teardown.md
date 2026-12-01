# Idle Teardown

Automatically destroys the lab's Azure resources after 45 minutes of inactivity, so nothing keeps billing when the lab isn't being used.

## What it does

A scheduled GitHub Actions workflow checks every 5 minutes whether the lakehouse resource group has been active recently. If it has been idle for 45 minutes or more, the workflow runs `terraform destroy`, which removes the resource group and everything in it.

The Terraform state is stored in a **separate** resource group and is never touched.

| | Resource group | Purpose | Managed by |
|---|---|---|---|
| Lab resources | `rg-cdc-lakehouse-poland` (Poland Central) | Lakehouse resources, torn down when idle | Terraform [`infra/main.tf`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/infra/main.tf) |
| State storage | `CDC_Lakehouse_Lab` | Holds the Terraform state blob in `sttfstatecdcdev001` | Created manually, not in Terraform |

## How it works

```
                every 5 min
GitHub Actions ───────────────► scripts/teardown-if-idle.sh
                                        │
                      ┌─────────────────┼───────────────────────┐
                      ▼                 ▼                       ▼
              RG doesn't exist?   No last-active tag?     Read last-active tag
              → exit, nothing     → exit, skip                  │
                to do               (check manually)            ▼
                                                      idle >= 45 min?
                                                       │          │
                                                      no         yes
                                                       ▼          ▼
                                                  do nothing   terraform destroy
```

1. **Activity signal:** The resource group carries a `last-active` tag holding a UTC timestamp. Terraform sets it when the RG is created, and [`scripts/touch-active.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/touch-active.sh) refreshes it.
2. **Check:** `teardown-if-idle.sh` reads the tag and calculates minutes since that time.
3. **Teardown:** If the idle time reaches `IDLE_TIMEOUT_MINUTES` (default 45), the script runs `terraform init` and `terraform destroy -auto-approve` in `infra/`. The legacy `IDLE_MINUTES` variable remains an optional fallback. Using Terraform rather than `az group delete` keeps the state file in sync with what actually exists.
4. **After teardown:** The RG no longer exists, so later runs exit immediately with "nothing deployed or already torn down". There is no repeated destroy loop.
5. **Redeploy:** `terraform apply` recreates the RG with a fresh `last-active` stamp, which restarts the 45-minute clock.

## Files

| Path | Role |
|---|---|
| [`.github/workflows/idle-teardown.yml`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/.github/workflows/idle-teardown.yml) | Scheduler: cron every 5 minutes, plus manual `workflow_dispatch` |
| [`scripts/teardown-if-idle.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/teardown-if-idle.sh) | Idle check and destroy logic |
| [`scripts/touch-active.sh`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/scripts/touch-active.sh) | Refreshes the `last-active` tag to keep the lab alive |
| [`infra/main.tf`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/infra/main.tf) | Defines the resource group and its `last-active` tag |
| [`infra/providers.tf`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/infra/providers.tf) | Provider config, including `prevent_deletion_if_contains_resources = false` |
| [`infra/backend.tf`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/infra/backend.tf) | Points Terraform at the state storage in `CDC_Lakehouse_Lab` |

## Configuration

| Setting | Where | Default |
|---|---|---|
| `RG` | Workflow `env` / script | `rg-cdc-lakehouse-poland` |
| `IDLE_TIMEOUT_MINUTES` | Workflow `env` / script | `45` |
| `IDLE_MINUTES` | Legacy script fallback | `45` |
| Cron schedule | Workflow `on.schedule` | `*/5 * * * *` |
| Location | [`infra/variables.tf`](https://github.com/Phadate/cdc-lakehouse-lab/blob/main/infra/variables.tf) | `germanywestcentral` |

## Keeping the lab alive

Anything that counts as activity should run:

```bash
bash scripts/touch-active.sh
```

Call it at the end of pipelines or jobs, or run it manually while you're working. If nothing refreshes the tag, the watcher destroys the resources about 45 minutes after deployment.

## Safety measures

- **State RG guard:** The script exits with an error if `RG` is set to `CDC_Lakehouse_Lab`.
- **Separate state storage:** Destroy only affects resources defined in [`infra/`](https://github.com/Phadate/cdc-lakehouse-lab/tree/main/infra). The state storage account was created manually and is not in the Terraform config.
- **Recommended lock:** Put a `CanNotDelete` lock on the state storage account to protect against accidental deletion.
- **Concurrency control:** The workflow uses a `concurrency` group so two checks never run a destroy at the same time.
- **Tag drift ignored:** `ignore_changes = [tags["last-active"]]` stops Terraform from resetting the tag the scripts update.
- **Non-Terraform resources:** `prevent_deletion_if_contains_resources = false` lets destroy delete the RG even if something outside Terraform was created in it. This is acceptable for a lab only.

## Limitations

- **Timing is approximate.** GitHub cron is best-effort and can be delayed by 5 to 15+ minutes, so treat 45 minutes as approximately 45 to 60 minutes.
- **Public repos:** Scheduled workflows are disabled after 60 days without repo activity. Re-enable them in the Actions tab if that happens.
- **All data is lost on teardown.** Anything stored in the lab resources goes with the RG.
- **No cost guarantee if the watcher fails.** Add an Azure budget alert on the RG as a safety net.
- **Faster service-level auto-stop is still worth setting** where available (for example Databricks `autotermination_minutes` and SQL serverless `auto_pause_delay_in_minutes`), since they react sooner than the watcher.

## See also

- [Authentication and permissions](authentication.md): how the workflow signs in to Azure and which roles it needs.