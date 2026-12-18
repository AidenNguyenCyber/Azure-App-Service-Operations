# Results and troubleshooting

[Project overview](../README.md) · [Full lab procedure](01-deployment-and-operations.md) · [Command reference](03-command-reference.md)

I deployed the PHP sample to staging, checked it there, and then swapped it into production. After configuring automatic scaling, I sent a load test to the production URL. The two captures below show the successful swap and the client metrics from the running test. My notes also record the setup steps and a Bash error I had to fix along the way.

## 1. Release through staging

The first production page said the web app was waiting for content. That gave me a useful starting point: the App Service hostname was reachable before I connected the sample repository.

I created a `staging` slot without cloning settings and configured its Deployment Center to use the public `Azure-Samples/php-docs-hello-world` repository, branch `master`. I checked the staging hostname and saw **Hello World!** before starting the swap. Staging and production had separate URLs, while both used the same App Service plan.

The swap capture shows the following state:

| Slot | Status | Configured traffic allocation |
|---|---|---|
| `webapp68158070` — production | Running | 100% |
| `webapp68158070-staging` | Running | 0% |

![Deployment slots and the successful staging-to-production swap notification](../images/01-successful-slot-swap.webp)

*Evidence E01: Azure reports that staging and production were successfully swapped. Both slots are running, with production retaining the ordinary traffic allocation.*

The release changed the content served by the production hostname. I then used the production default domain for the load test. The `0%` beside staging describes its configured traffic allocation; it does not mean the staging URL has been removed or cannot be opened directly.

The rollback option in my notes was to swap the same slots again if staging still held the previous version. I did not record a rollback run. Before using that option, I would check what each slot currently contains, since another deployment to staging could replace the version I intended to restore.

## 2. Fix the Bash placeholder error

My first scaling command returned:

```text
No such file or directory
```

I had copied the handout's angle-bracket placeholders into Cloud Shell. In Bash, `<` and `>` have a meaning: they redirect input or output. They are not part of an Azure resource name.

I replaced the placeholders with the actual lab names and kept the variables quoted:

```bash
rg="az104-rg9-lod68158070"
app="WebApp68158070"
plan="ASP-az104rg9lod68158070-bb92"

az appservice plan update \
  --resource-group "$rg" \
  --name "$plan" \
  --elastic-scale true

az webapp update \
  --resource-group "$rg" \
  --name "$app" \
  --slot staging \
  --minimum-elastic-instance-count 1
```

These are the December 8 lab names. For a new run, I would copy the current plan name from the production app's Overview page, leaving out the pricing tier shown beside it. I would also confirm the active Azure subscription before treating a “not found” response as a deployment problem.

The second command targets **staging**, as the handout instructed. It is not a record of changing production's minimum. The load test still belongs on the production URL: App Service automatic scaling does not respond to deployment-slot traffic. The [command reference](03-command-reference.md) keeps the configuration and verification commands together.

## 3. Read the load-test capture

The run was named `TestRun_12/8/2026_3:03:32 PM`. Its client metrics show `Request1`, a P90 response-time view, and 10-second groups. The dashboard was still running when I captured it: the Stop action was available, and the insights area was waiting for completion.

![Azure Load Testing client dashboard showing 50 virtual users and the response-time, throughput, and error charts](../images/02-load-test-client-metrics.webp)

*Evidence E02: the original client-metrics dashboard. The banner above the charts also states that server-side metrics are not configured.*

| Metric | Reading in the capture | How I interpret it |
|---|---|---|
| Virtual users | 50 maximum | The load rises to 50 and then levels off. |
| Successful response time | `100.63 ms` in the Request1 P90 legend | This is the displayed percentile value in the captured view. The P90 line changes over time; it is not a completed-run summary or a claim that every request took 101 ms. |
| Requests per second | Approximately 800 at the highest visible point | This is an estimate from the graph of 10-second averages, not a measured instantaneous peak or a sustained rate for the whole run. |
| Errors | 0 across the visible chart | No errors appear in that interval. The capture does not cover a completed run's final totals. |

Throughput rises and falls while the virtual-user count remains flat. Those curves describe what happened at the client. They do not identify the cause of each change or show how many App Service instances were handling requests.

The original Word report included a redrawn version of these curves for readability. This repository uses the original dashboard capture as the evidence.

Microsoft's [results-dashboard guide](https://learn.microsoft.com/en-us/azure/app-testing/load-testing/how-to-understand-test-run-results-dashboard) explains the filters, statistics, and separate client, server, and engine views.

## 4. What the scaling settings tell me

My lab notes record automatic scaling enabled on the plan and **Maximum burst set to 2**. That defines a ceiling the plan can scale toward. It does not prove that the test caused two instances to serve requests.

The distinction matters here because server-side metrics were not configured in the captured run. I can report the load level, visible response-time value, throughput curve, and error count. I cannot use those client charts alone to confirm a scale-out event.

On a repeat run, I would collect the production app's `AutomaticScalingInstanceCount` before and during the test, alongside its HTTP traffic and resource metrics. That count can include a prewarmed instance when one is deployed, so a value of two would still need to be interpreted correctly. See [App Service automatic scaling](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling).

I would also keep **Engine health** separate from the application's own health. Engine CPU and memory describe the load generators. To investigate the web app, I need the App Service metrics or configured server-side metrics for its resources.

## 5. Troubleshooting reference

| Symptom | What I would check next |
|---|---|
| Staging still shows the initial placeholder page | Confirm I am inside the staging slot, then check Deployment Center's repository, branch, and deployment logs. Refresh after deployment completes. |
| The sample appears at the wrong hostname | Compare the browser address with the default domain on the relevant slot's Overview page. A staging hostname contains `-staging`. |
| A swap seems stuck or its result is unclear | Check the notification and operation status before starting another swap. A second successful swap can reverse the release. |
| Bash returns `No such file or directory` | Remove literal angle-bracket placeholders and use the correct quoted resource variables. |
| Azure cannot find the App Service plan | Check the subscription, resource group, and exact plan name. Do not include the pricing tier in the name. |
| Load-test charts are blank | Check whether the engine is still provisioning. When executing, verify that the HTTP request has the complete production HTTPS URL. |
| Virtual users increase but scale-out is unclear | Confirm the production target and scaling settings, then inspect the automatic-scaling instance metric and server-side resource metrics. |
| Latency or errors increase | Compare client metrics with application metrics and engine health. Check whether the app or the load generator is limiting the test. |

## 6. What I would capture on the next run

I would keep the successful deployment and swap checks, then add the final test state, duration, summary statistics, and exported results. Before starting the load, I would configure server-side monitoring and record a baseline instance count. During the run, I would compare the same time window across client responses, App Service metrics, and engine health.

That would let me answer two separate questions with the right evidence: **how did the application respond to the load, and what did the platform do to handle it?** The current record answers the first for the visible interval and documents the scaling configuration used for the experiment.

The complete sequence, including stopping the test and cleaning up the lab resources, is in the [deployment and operations guide](01-deployment-and-operations.md).
