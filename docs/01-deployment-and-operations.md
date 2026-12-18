# Deploy, release, and load-test the web app

[Project overview](../README.md) · [Results and troubleshooting](02-results-and-troubleshooting.md) · [Command reference](03-command-reference.md)

This guide follows the five tasks in my App Service lab: create the hosting environment, add staging, deploy the PHP sample, swap it into production, and test production under load. The scenario was moving an application from an older web server to managed hosting. I used a small sample app so I could concentrate on the deployment and operating steps.

The original run is recorded on the [results page](02-results-and-troubleshooting.md). The instructions here also explain how to repeat it with new resource names.

## 1. Create the web app and plan

Use an Azure lab subscription with permission to create an App Service plan, web app, deployment slot, and load-testing resource. Check that the chosen region has the required quota before beginning.

Open **App Services → Create → Web App**. The original deployment used these values:

| Portal field | Original lab value |
|---|---|
| Resource group | `az104-rg9-lod68158070` |
| Web app | `WebApp68158070` |
| Publish | Code |
| Runtime | PHP 8.5 |
| Operating system | Linux |
| Region | East US |
| App Service plan | Premium V3, `P1v3` with 8 GB memory |
| Plan name | `ASP-az104rg9lod68158070-bb92` |

Keep zone redundancy at the lab's default. When rebuilding the environment, use your assigned resource group and an available app name. Select the supported PHP runtime required by your exercise, and copy the plan name Azure actually creates. The [command reference](03-command-reference.md) includes checks for the current environment.

Select **Review + create → Create → Go to resource**. Check that the app is **Running**, then open **Overview → Default domain**. My initial page said the app was waiting for content. That was a useful first check: the hosting environment answered before I deployed the sample.

If creation is blocked by regional quota, check the deployment error and use another region approved for the lab, such as East US 2. Keep the selected app, plan, and region together in your notes so later commands target the right resources.

## 2. Add the staging slot

From the production app, open **Deployment → Deployment slots → Add**. Enter `staging`, select **Do not clone settings**, and add the slot. Refresh the list and open the new staging resource.

Compare the two default domains before deploying anything. The staging address identifies the `staging` slot; copy both addresses from their Overview pages rather than constructing them from memory.

| Slot | Purpose in this lab |
|---|---|
| Production | The normal application URL and the later load-test target |
| Staging | A separate URL for checking the new code before the swap |

Both slots share the App Service plan. Staging separates the deployed application version and its settings; it does not provide a separate pool of compute resources. It is also a live web endpoint, so a staging URL alone should not be treated as a privacy boundary. Microsoft's [deployment-slot guidance](https://learn.microsoft.com/en-us/azure/app-service/deploy-staging-slots) describes the slot behavior and available settings.

Before continuing, check the portal heading. Actions intended for staging should show the app and `/staging`, not only the production app name.

## 3. Deploy the PHP sample to staging

### Enable the publishing method used by the lab

On the **staging slot**, open **Settings → Configuration → General settings**. Enable **SCM Basic Auth Publishing Credentials** for this exercise and apply the change.

This setting belongs to the deployment method used here. External Git uses basic authentication; it is not the same setup as a GitHub Actions deployment using a federated identity. See Microsoft's [deployment authentication methods](https://learn.microsoft.com/en-us/azure/app-service/deploy-authentication-types).

### Connect External Git

Open **Deployment → Deployment Center → Settings**. In the recorded Linux lab's portal layout, choosing **Manual Deployment (Push)** exposed **External Git**. The settings used were:

| Setting | Value |
|---|---|
| Source | External Git |
| Repository | `https://github.com/Azure-Samples/php-docs-hello-world` |
| Branch | `master` |
| Repository type | Public |

Save the configuration and allow the deployment to finish. These values record the sample and branch used by this lab. If repeating it later, confirm that the selected branch still contains the intended sample. If External Git is not offered in the current portal, check the available Deployment Center options and use the method approved for that lab, noting the change from this sequence.

### Check the staged application

Open **staging → Overview → Default domain**. My staged site displayed:

```text
Hello World!
```

If the waiting-for-content page remains, first confirm that you opened staging. Refresh after the deployment completes and inspect **Deployment Center → Logs** for a source, build, or publishing error. Check the repository URL and branch before changing the runtime or repeating the deployment.

At this point, staging serves the sample while the production hostname still serves its previous content. Keep that distinction clear before starting the swap.

## 4. Swap staging into production

Return to **Deployment → Deployment slots → Swap**. Choose **staging** as the source and **production** as the target. Review the selections, then start the swap once.

Open the notification panel and wait for the operation's result before clicking again. My saved capture includes the successful swap notification and these slot states:

| Slot | Status | Traffic allocation |
|---|---|---|
| Production | Running | 100% |
| Staging | Running | 0% |

The production hostname remained the normal entry point. The swap changed which application content it served. The traffic percentages in the slot list describe routing allocation; they are not a measure of instance count.

Open **production → Overview → Default domain** and verify `Hello World!`. Copy the complete production HTTPS URL for the load test. Confirm it against the production Overview page instead of using the staging tab that may still be open.

### Rollback option

If a repeat release fails its checks and staging still contains the previous working production version, swap the same two slots again to restore that version. Check the current contents and slot-specific settings before doing so. This is the rollback procedure to use when needed; the recorded lab shows the successful release swap, not a separate rollback test.

## 5. Configure automatic scaling

App Service automatic scaling responds to incoming HTTP traffic. Azure Monitor autoscale is a different option that uses metric or schedule rules. This lab used **Automatic**, without creating CPU thresholds or a scaling schedule.

### Set the resource names in Bash

Copy the plan name from the production app's Overview page, excluding any pricing-tier text displayed beside it. Open Azure Cloud Shell and choose **Bash**. For the original environment, the variables were:

```bash
rg="az104-rg9-lod68158070"
app="WebApp68158070"
plan="ASP-az104rg9lod68158070-bb92"
```

Replace all three values for a new run, then use the same shell for the following commands.

### Enable automatic scaling on the plan

```bash
az appservice plan update \
  --resource-group "$rg" \
  --name "$plan" \
  --elastic-scale true
```

Wait for a successful result. If Azure cannot find the plan, compare the variable with the exact plan name and resource group shown in the portal.

### Apply the staging minimum from the handout

The source procedure included this command:

```bash
az webapp update \
  --resource-group "$rg" \
  --name "$app" \
  --slot staging \
  --minimum-elastic-instance-count 1
```

It targets staging. Inspect the production app's own scaling settings separately; the staging command does not establish the production minimum. More importantly, traffic sent directly to a deployment slot does not drive App Service automatic scaling. The load test must use production.

### Set the maximum burst

On the **production app**, open **Scale out (App Service plan)**, choose **Automatic**, and set **Maximum burst** to **2**. In the recorded procedure, the minimum and always-ready settings were left unchanged. Save the change and wait for confirmation.

A maximum burst of two is a ceiling of two total plan instances, not two additional instances. It does not establish that the application actually scaled to two during the test. Microsoft's [automatic-scaling documentation](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling) explains the plan limit and app-level settings.

### The Bash mistake I corrected

My first attempt returned `No such file or directory` because I pasted the handout's angle-bracket placeholders. Bash interpreted the brackets as redirection operators. I replaced them with the actual resource names stored in quoted variables, as shown above. The [command reference](03-command-reference.md) keeps the corrected commands together.

## 6. Create and run the production load test

### Create the load-testing resource

From the production app, open **Diagnose and solve problems → Load Test your App → Create Load Test**. Choose **Create**, enter a unique resource name, and select the assigned resource group and region. My run used `holoholo2324321` in East US.

Select **Review + create → Create**, then open the new resource. Creating the workspace does not yet define which application endpoint to test.

### Add the HTTP request

On the load-testing resource's **Overview → Get started** page, choose the option to create a test by adding HTTP requests. Add a request on the **Test plan** tab. If the current portal opens the basic single-URL form instead, enable its advanced settings to expose the request list.

Paste the complete **production** HTTPS URL and use the sample app's home page. Check the hostname against the production app's Overview page; do not use the staging endpoint. Review the configured virtual users, ramp-up, and duration before starting. The retained dashboard reaches **50 virtual users**; my notes do not preserve every original load-configuration field, so record those choices explicitly in a new run.

Create the test and open the newest entry under **Test runs**. The recorded run was `TestRun_12/8/2026_3:03:32 PM`. The current [HTTP load-test quickstart](https://learn.microsoft.com/en-us/azure/app-testing/load-testing/quickstart-create-and-run-load-test) covers both the single-URL and multiple-request forms.

### Read the dashboard while the test runs

| View or stage | What to check |
|---|---|
| Provisioning | Azure is preparing the load generator; empty charts can be expected at this stage. |
| Executing | Client-side charts should begin filling as requests reach the target. |
| Client-side metrics | Virtual users, successful-response latency, requests per second, and errors |
| Engine health | CPU and memory of the load generator |
| App Service metrics | Resource usage and instance information for the application being tested |

Engine health does not show the web app's CPU or memory. For a new scaling investigation, collect App Service metrics over the same time window as the load test. Enable the relevant server-side metrics in the test configuration if needed.

Once all four client-side charts contain data, capture them together with the selected request, aggregation, and time range. If the lab permits early termination and the run is still executing, use **Stop → Stop** to confirm. Keep the final run status and any exported results as well as the chart capture.

## 7. Interpret the recorded results

The visible test interval reached 50 virtual users, showed zero errors, and displayed a P90 successful-response time of **100.63 ms**. Throughput varied; the estimated peak was about **800 requests per second** in the chart's 10-second averages. The [results page](02-results-and-troubleshooting.md) keeps the readings with their evidence and explains their limits.

The test capture did not include server-side metrics, so it does not confirm two traffic-serving instances. On a repeat run, compare **App Service → Monitoring → Metrics → AutomaticScalingInstanceCount** before and during load. That metric can include a deployed prewarmed instance; interpret the count with the request and resource metrics rather than assuming every counted instance served requests.

## 8. Finish or retain the environment

For the hosted lab, save the results and use the lab platform's **End** action when finished. For a personal subscription, first check which resources belong to this exercise. Remove the disposable web app, its slots, the dedicated App Service plan, and the load-testing resource when they are no longer needed. Preserve a plan or resource group if another application still uses it.

If retaining the environment, stop any running test and record the app names, both slot URLs, deployment source, scaling settings, and test configuration. Review the publishing method before using the setup beyond the lab. Disabling SCM basic authentication later requires changing any deployment process that depends on it.

---

[Return to the project overview](../README.md) · [Review the results and troubleshooting](02-results-and-troubleshooting.md) · [Open the command reference](03-command-reference.md)
