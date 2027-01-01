# ParcelPoint --- Campus Parcel Collection Desk

## 1. Project Overview

ParcelPoint is a lightweight campus parcel collection application
developed using HTML, CSS and JavaScript.

It helps mailroom staff register parcels, assign storage zones, monitor
occupancy and manage parcel collection.

Parcel records are stored in browser localStorage. This is a
demonstration application and does not provide shared database
synchronization.

## 2. Technology Stack

  Area             Technology
  ---------------- --------------------------------------------------
  Frontend         HTML, CSS, JavaScript
  Storage          Browser localStorage
  Testing          Node.js built-in test runner
  Infrastructure   Terraform, Microsoft Azure
  CI/CD            GitHub Actions
  Authentication   Azure OIDC
  Web Server       Nginx
  Monitoring       Prometheus, Grafana
  Exporters        Node Exporter, Blackbox Exporter, Nginx Exporter

## 3. Application Features

### Parcel Management

-   Register new parcels.
-   Assign parcels to storage zones.
-   View parcel details and collection status.
-   Mark parcels as collected.
-   Undo collection and reset demonstration data.

### Zone Occupancy Monitoring

  Zone       Capacity
  -------- ----------
  Zone A            4
  Zone B            3
  Zone C            3

Only parcels with Awaiting status count towards occupancy.

-   Normal: below 75%.
-   Warning: 75% or above, but below 100%.
-   Full: 100%.

Registration is blocked when a zone reaches full capacity.

### Search and Filtering

-   Search parcels.
-   Filter by storage zone.
-   Enable or disable awaiting-only filtering.
-   Combine search and filters.
-   Display the visible parcel count.

## 4. Local Setup and Testing

Requirements:

-   Node.js 20 or later.
-   Python 3.

Start the application locally:

``` bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory site
```

Open <http://localhost:8000/>.

Run application tests:

``` bash
node --test tests/parcels.test.js
```

Latest verified test result: **10 tests passed**.

## 5. Azure Infrastructure and Terraform

Terraform configuration is maintained in the `infra/` directory.

Infrastructure resources include:

-   Azure Virtual Network and subnet.
-   Network Security Group.
-   Public IP address.
-   Network Interface.
-   Linux Virtual Machine.

The project uses an AzureRM remote backend with Azure AD authentication
and remote state locking.

Useful validation commands:

``` bash
cd infra
terraform fmt -check -recursive
terraform validate
terraform plan
```

The Terraform OIDC test workflow verifies remote backend authentication,
state access and a read-only infrastructure plan.

The verified plan reported no infrastructure changes. No infrastructure
was applied by that test workflow.

Review all plans before applying changes. Do not perform destructive
changes without authorization.

## 6. GitHub Actions CI/CD

Workflow files are maintained in `.github/workflows/`.

  -----------------------------------------------------------------------
  Workflow                            Purpose
  ----------------------------------- -----------------------------------
  `ci.yml`                            Application tests, Terraform
                                      validation and artifact packaging

  `deploy.yml`                        Deployment after successful CI

  `rollback.yml`                      Manual release rollback

  `terraform-oidc-test.yml`           Terraform OIDC and read-only plan
                                      verification

  `azure-oidc-test.yml`               Azure OIDC authentication
                                      verification

  `deployment-permission-test.yml`    Deployment permission verification
  -----------------------------------------------------------------------

### CI Pipeline

-   Runs application tests.
-   Checks Terraform formatting and validation.
-   Packages the application.
-   Generates a SHA-256 checksum.
-   Publishes the build artifact.

### CD Pipeline

-   Uses GitHub Actions Azure OIDC authentication.
-   Retrieves the artifact from the successful CI run.
-   Verifies the artifact checksum.
-   Deploys the release to the Azure VM.
-   Verifies application health, version and build information.

Deployments use a protected production environment and deployment
concurrency control.

### Failure Demonstration

A temporary failing test was introduced to demonstrate that CI detects
test failures and prevents the normal release pipeline from proceeding.

The failing test was subsequently removed, and the CI pipeline passed
again.

## 7. Deployment and Recovery

Application URL:

<http://20.219.54.114>

Verification endpoints:

-   `/health.json`
-   `/version.json`

Verified release references:

  Release   Version   Build
  --------- --------- --------------------------
  V1        1.0.0     `v1-2-9704f69-headerfix`
  V2        2.0.0     `v5-1-3cb2e2b`

The deployment process maintains versioned releases and supports
rollback to a retained release.

V1 rollback and V2 restoration were verified successfully.

Recovery time should be reported only when supported by recorded
timestamps.

## 8. Monitoring and Alerting

Monitoring configuration is maintained in `monitoring/`.

Components:

-   Prometheus --- metrics collection.
-   Grafana --- dashboards and alert visualization.
-   Node Exporter --- VM metrics.
-   Blackbox Exporter --- HTTP availability and response checks.
-   Nginx Exporter --- Nginx metrics.

### Configured Alert Rules

1.  WebsiteDown
2.  HighCPUUsage
3.  HighMemoryUsage
4.  HighDiskUsage
5.  PrometheusTargetDown
6.  PrometheusScrapeMissing

The alert rules were validated using Prometheus tooling. Alert
notifications were tested.

### Grafana Dashboards

Three dashboard exports are maintained in
`monitoring/grafana/dashboards/`:

-   Infrastructure Monitoring.
-   Nginx Monitoring.
-   Alert Status.

V1 and V2 release-reference annotations are recorded on the VM CPU usage
panel. These annotations were recorded retrospectively and do not
represent the original deployment timestamps.

### Azure Monitor

Azure Monitor was used to inspect VM CPU metrics and Azure Activity Log
events.

Historical V1 Prometheus time-series data was not available in the
retained backup, so a numerical V1-versus-V2 monitoring comparison is
not claimed.

## 9. Repository Structure

``` text
ParcelPoint_Application/
├── .github/
│   └── workflows/
├── infra/
├── monitoring/
│   └── grafana/
│       └── dashboards/
├── scripts/
├── site/
├── tests/
├── evidence/
└── README.md
```

## 10. Submission Evidence

Supporting evidence should include:

-   Application V2 screenshots.
-   Successful CI and CD workflow runs.
-   Failed CI demonstration.
-   Terraform OIDC verification and read-only plan.
-   V1 and V2 release verification.
-   Rollback and recovery evidence.
-   Grafana dashboards and alert notifications.
-   V1 and V2 release annotations.
-   Azure Monitor CPU metrics and Activity Log.
-   Team contributions and recovery-time measurements, where available.

Do not commit credentials, private keys, Terraform state files, binary
plans or sensitive information.
## 19. Project Cleanup After Trainer Authorization

After completing the ParcelPoint demonstration and collecting the required evidence, Azure infrastructure will be cleaned up with trainer approval.

The cleanup procedure is:

1. Stop the ParcelPoint application and monitoring services running on the Azure VM.
2. Back up the Terraform state and project evidence.
3. Navigate to the `infra/` directory and run `terraform init`.
4. Run `terraform state list` to identify Terraform-managed resources.
5. Run `terraform plan -destroy` to review the resources scheduled for deletion.
6. After trainer authorization, execute `terraform destroy`.
7. Verify in the Azure Portal that the Terraform-managed resources have been removed.
8. Check for remaining resources, such as storage accounts and managed identities, and remove them only if authorized.
9. Retain the Terraform state, repository and evidence backups unless their deletion is explicitly approved.

Cleanup verification will be recorded in `evidence/cleanup/`.
