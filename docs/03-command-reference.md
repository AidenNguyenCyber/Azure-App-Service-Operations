# Command reference

[Project overview](../README.md) · [Operations guide](01-deployment-and-operations.md)

These commands are for **Bash in Azure Cloud Shell**, matching the shell used in the lab. The configuration blocks below change Azure settings when run. The separate inspection script only reads configuration.

## 1. Set the names once

Use the names from the current environment. The values below are the actual December 8 lab names; update them before using another subscription or deployment.

```bash
rg="az104-rg9-lod68158070"
app="WebApp68158070"
plan="ASP-az104rg9lod68158070-bb92"
```

Run the blocks in the same Cloud Shell session. Copy the plan name from Azure without the pricing-tier text in parentheses. `plan` refers to the App Service plan resource; it is not the name of the web app or the staging slot.

My first attempt used angle-bracket placeholders directly in Bash and returned **No such file or directory**. `<` and `>` have shell meanings. Replacing the placeholder text with quoted variables fixed the input problem.

Check the active subscription before changing anything:

```bash
az account show --query '{Name:name,Subscription:id}' --output table
```

## 2. Recorded automatic-scaling commands

Enable automatic scaling on the existing plan:

```bash
az appservice plan update \
  --resource-group "$rg" \
  --name "$plan" \
  --elastic-scale true
```

Set the staging minimum specified by the handout:

```bash
az webapp update \
  --resource-group "$rg" \
  --name "$app" \
  --slot staging \
  --minimum-elastic-instance-count 1
```

The recorded workflow then used the **production app → Scale out → Automatic** page to set **Maximum burst = 2**, leaving the other minimum/always-ready settings unchanged. The command above targets staging; it does not establish the production app's minimum. Deployment-slot traffic also does not drive automatic scaling, which is why the test used the production URL.

For a repeat deployment, the CLI can set the plan ceiling directly:

```bash
az appservice plan update \
  --resource-group "$rg" \
  --name "$plan" \
  --elastic-scale true \
  --max-elastic-worker-count 2
```

This last block is a CLI equivalent for future use, not an additional command captured in the original run. It changes a limit; it does not show that the platform has added an instance. See the [automatic scaling instructions](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling) and [plan update reference](https://learn.microsoft.com/en-us/cli/azure/appservice/plan#az-appservice-plan-update).

## 3. Confirm the production and staging hostnames

Read both directly from Azure:

```bash
production_host=$(az webapp show \
  --resource-group "$rg" \
  --name "$app" \
  --query defaultHostName --output tsv)

staging_host=$(az webapp show \
  --resource-group "$rg" \
  --name "$app" \
  --slot staging \
  --query defaultHostName --output tsv)

printf 'Production: https://%s\nStaging: https://%s\n' "$production_host" "$staging_host"
```

Compare these with the **Overview → Default domain** values. Visit staging to validate the deployment; use production for the load test. Copy the complete generated hostname instead of assuming a particular naming pattern.

After a successful swap, the production hostname should serve the deployed sample. Check the returned content as well as whether the page opens.

## 4. Read the current app and plan configuration

From the repository root, run:

```bash
bash scripts/inspect-app-service.sh "$rg" "$app" "$plan" staging
```

The [inspection script](../scripts/inspect-app-service.sh) reports the active subscription name, plan tier, automatic-scaling flag, maximum burst, app/slot state, default hostnames, and runtime configuration. It requires an authenticated Azure CLI session with permission to read those resources.

It uses `show` operations only. It does not deploy the sample, swap slots, change capacity, read publishing credentials, or start a load test. It stops on a failed CLI command so that a missing app or incorrect resource group is not silently treated as a valid result.

The script was added when documenting this project. Its Bash syntax and commands were reviewed; it was not executed against the original lab subscription. Save any fresh output with the date and current resource names rather than treating it as evidence from December 8.

## 5. Collect the missing scaling evidence on a repeat run

Before starting the load test, open the production app's **Monitoring → Metrics** page and select `AutomaticScalingInstanceCount`. Use a time range that includes the period before, during, and after the test. Add App Service resources to the load test's server-side metrics view if that workflow is available.

Record the configured limits and actual metric history separately. A prewarmed instance can be included in the count, so inspect what the instances were doing before saying that two were serving requests. Load-generator **Engine health** is a separate view and does not measure the app's CPU or memory.

For the new test, record the target URL, virtual-user target, ramp-up, duration, test status, and final result export. The original notes preserve the observed 50-user plateau, but not every input setting needed to reproduce the exact request curve. Use the [load-test guide](https://learn.microsoft.com/en-us/azure/app-testing/load-testing/quickstart-create-and-run-load-test) when defining a new run.

## References

- [App Service plan commands](https://learn.microsoft.com/en-us/cli/azure/appservice/plan)
- [Web app commands](https://learn.microsoft.com/en-us/cli/azure/webapp)
- [Web app runtime configuration](https://learn.microsoft.com/en-us/cli/azure/webapp/config)
- [App Service automatic scaling](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling)
