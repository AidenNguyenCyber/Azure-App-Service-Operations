# Azure App Service Operations

![Azure App Service Operations — otter managing a staging and production release](assets/azure-app-service-operations-otter-banner.png)

## Project overview

I deployed Microsoft's PHP Hello World sample to a staging slot in Azure App Service, checked it in the browser, and swapped it into production. I then configured automatic HTTP scaling and used Azure Load Testing to see how the production app responded as traffic increased.

The lab followed a migration scenario for an aging on-premises web server. I used a Linux App Service plan so I could focus on the application release, slot settings, and scaling behavior while Azure managed the underlying hosting platform.

The release succeeded, and the load test reached **50 virtual users with zero errors during the interval shown below**. I set the maximum burst to two instances. The saved results do not include the App Service instance metrics needed to confirm how many served requests.

## Project documentation

The README summarizes the deployment and verified results. These files contain the step-by-step work, evidence, and commands.

| Document | Contents |
|---|---|
| [Deployment and operations guide](docs/01-deployment-and-operations.md) | Create the web app, deploy to staging, swap to production, configure scaling, and run the load test. |
| [Results and troubleshooting](docs/02-results-and-troubleshooting.md) | Screenshots, load-test findings, the Bash command error, and the limits of the recorded scaling evidence. |
| [Command reference](docs/03-command-reference.md) | Commands for inspecting, configuring, and validating the App Service resources. |
| [App Service inspection script](scripts/inspect-app-service.sh) | Read-only Bash script that reports app and hosting-plan settings. |

## Environment

| Component | Recorded lab configuration |
|---|---|
| Resource group | `az104-rg9-lod68158070` |
| Web app | `WebApp68158070` |
| Runtime | PHP 8.5, deployed as code |
| Operating system / region | Linux / East US |
| App Service plan | `ASP-az104rg9lod68158070-bb92` |
| Plan tier | Premium v3, P1v3 |
| Deployment slot | `staging`, created with **Do not clone settings** |
| Application source | [Azure-Samples/php-docs-hello-world](https://github.com/Azure-Samples/php-docs-hello-world), branch `master` |
| Deployment method | External Git through the staging slot's Deployment Center |
| Scaling | Automatic HTTP scaling; maximum burst set to 2 |
| Load testing resource | `holoholo2324321`, East US |
| Test target | The production app's complete HTTPS default-domain URL |

These are the names from the December 8 lab. For another run, use the resources assigned to that session and copy the actual default domains from Azure.

### Release and test flow

```mermaid
flowchart TB
    source["Microsoft PHP sample"]
    subgraph plan["One Linux App Service plan"]
        staging["Staging slot"]
        production["Production slot"]
    end
    test["Azure Load Testing"]
    results["Client-side results"]
    source -->|"Deploy with External Git"| staging
    staging <-->|"Manual slot swap"| production
    test <-->|"HTTP requests and responses"| production
    test --> results
```

The slots have separate application URLs and configurations, but share the plan's compute resources. Staging gave me a place to check the new content before the swap. It was not a separate server or an access-restricted environment. See [App Service deployment slots](https://learn.microsoft.com/en-us/azure/app-service/deploy-staging-slots).

## The release

The new production app first showed its waiting-for-content page. After creating the staging slot, I enabled the SCM publishing setting required by the lab's deployment method, connected the public PHP sample repository, and confirmed **Hello World!** at the staging URL.

I then selected **staging → production** in the swap dialog and checked the notification before doing anything else. Azure reported a successful swap:

![Successful staging and production slot swap, with both slots running](images/01-successful-slot-swap.webp)

*Production is running with 100% of the configured traffic allocation. Staging is also running, with 0% of that allocation.*

I checked the production hostname afterward and copied that URL for the load test. The hostname stayed the same; the content it served changed. A staging allocation of 0% does not prevent someone from visiting the staging hostname directly.

## What the load test showed

I captured the `Request1` dashboard while the test was running, with results grouped into 10-second intervals:

| Metric | Visible result | What it shows |
|---|---|---|
| Virtual users | 50 maximum | The generated load reached 50 and leveled off. |
| Response time | 100.63 ms in the P90 legend | A reading from the displayed view, not a saved final-run summary. |
| Requests per second | Approximately 800 at the highest visible point | An estimated peak of the plotted averages, not sustained throughput. |
| Errors | 0 during the visible interval | No errors appear in that captured portion of the run. |

![Original load-test dashboard showing users, response time, throughput, and errors](images/02-load-test-client-metrics.webp)

*The dashboard also says server-side metrics were not configured for this test view. Its client charts describe what the load generator experienced.*

The plan's two-instance maximum was a configuration limit. To check actual scaling on a repeat run, I would capture the App Service instance metric over the same period and inspect the instance activity. `AutomaticScalingInstanceCount` can include a deployed prewarmed instance, so a count of two alone would still need interpretation. The [results and troubleshooting guide](docs/02-results-and-troubleshooting.md) identifies the additional metrics needed to verify scaling.

## Troubleshooting: incorrect Bash placeholders

My first scaling command returned **No such file or directory**. I had copied angle-bracket placeholders from the handout into Bash. Bash treated those brackets as input/output redirection.

I replaced them with the actual resource names in quoted variables and reran the commands. The corrected commands are in the [App Service command reference](docs/03-command-reference.md). The problem was in the Bash input; the Azure resources did not need changing.

## Operational considerations

**Check the slot before changing anything.** The production app and staging slot have similar pages. I needed to confirm the heading and hostname before configuring deployment or collecting a result.

**Use the production URL for this scaling test.** App Service automatic scaling responds to HTTP traffic on the production app; deployment-slot traffic does not drive this feature. This is also different from Azure Monitor autoscale rules based on CPU, memory, or schedules. [Microsoft's automatic scaling guide](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling) explains the settings used here.

**Read the dashboard in context.** Client response time, load-generator health, and App Service resource metrics answer different questions. I recorded client performance while the test was running. Final statistics, production capacity, and actual scaling would need additional measurements.

**Keep a rollback path in mind.** After a swap, staging can hold the previous production content. Swapping back is a recovery option if that version is still intact. I documented the procedure, but did not record a rollback execution in this lab.

## Repeat the lab or clean up resources

The [deployment and operations guide](docs/01-deployment-and-operations.md) covers staging, deployment, scaling, load testing, monitoring, and cleanup. The optional inspection script only reads the app and plan configuration.

When repeating the exercise, record the load-test settings and capture App Service metrics alongside the client dashboard. When finished, remove only the disposable resources that belong to the exercise. Check whether another app uses the plan before deleting it.

## References

This project follows **AZ104 Lab 09a: Implement Web Apps**. The screenshots are from my December 8 run, and the PHP application comes from Microsoft's sample repository.

- [PHP Hello World sample](https://github.com/Azure-Samples/php-docs-hello-world)
- [Deployment slots and swap behavior](https://learn.microsoft.com/en-us/azure/app-service/deploy-staging-slots)
- [Deployment Center and source control](https://learn.microsoft.com/en-us/azure/app-service/deploy-continuous-deployment)
- [App Service automatic scaling](https://learn.microsoft.com/en-us/azure/app-service/manage-automatic-scaling)
- [Create an HTTP load test](https://learn.microsoft.com/en-us/azure/app-testing/load-testing/quickstart-create-and-run-load-test)
- [Read the load-test dashboard](https://learn.microsoft.com/en-us/azure/app-testing/load-testing/how-to-understand-test-run-results-dashboard)
