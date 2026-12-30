# ParcelPoint — Campus Parcel Collection Desk (V2)

ParcelPoint is a lightweight campus parcel collection application built using HTML, CSS and JavaScript. It allows mailroom staff to register parcels, assign storage zones, track collections and monitor zone capacity.

The application uses browser-local storage for parcel records. It does not provide a shared database or synchronize records between different machines.

## 1. Technology Stack

- Frontend: HTML, CSS and JavaScript
- Application storage: Browser localStorage
- Testing: Node.js built-in test runner
- Infrastructure: Terraform and Azure
- CI/CD: GitHub Actions
- Monitoring: Prometheus, Grafana, Node Exporter and Blackbox Exporter
- Web server: Nginx

## 2. Application Features

### Parcel Management
- Register new parcels.
- Assign parcels to storage zones.
- View parcel details and collection status.
- Mark parcels as collected.
- Undo collection and reset demo data.

### Zone Occupancy Monitoring

Three storage zones are available:

| Zone | Capacity |
|---|---:|
| Zone A | 4 |
| Zone B | 3 |
| Zone C | 3 |

Only parcels with Awaiting status count towards occupancy.

Occupancy status:
- Normal: below 75%.
- Warning: 75% or above, but below 100%.
- Full: 100%.

Registration is blocked when a zone reaches full capacity.

### Search and Filtering
- Search parcels.
- Filter parcels by storage zone.
- Enable or disable the awaiting-only filter.
- Combine search and filters.
- Display the visible parcel count.

## 3. Run Locally

Requirements:
- Node.js 20 or later.
- Python 3.

Start the local application:

```bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory site
```

Open:

`http://localhost:8000/`

Run the application tests in another terminal:

```bash
node --test tests/parcels.test.js
```

Check the application health and version:

```bash
curl -f http://localhost:8000/health.json
curl -f http://localhost:8000/version.json
```

## 4. Application Testing

The ParcelPoint V2 test suite covers:

- Initial parcel records.
- Search and filtering.
- Parcel registration.
- Invalid and full-zone registration rejection.
- Collection and undo operations.
- Zone occupancy thresholds.
- Awaiting-only filtering.
- Occupancy updates.

**Latest verified result: 10 tests passed.**

## 5. Azure Infrastructure and Terraform

Terraform manages the ParcelPoint Azure infrastructure, including:

- Azure Virtual Network and subnet.
- Network Security Group.
- Public IP address.
- Network Interface.
- Linux Virtual Machine.

Terraform uses an AzureRM remote backend with Azure AD authentication and state locking.

Infrastructure configuration is maintained under `infra/`.

Useful commands:

```bash
cd infra
terraform fmt -check -recursive
terraform init
terraform validate
terraform plan
```

Review the plan before applying infrastructure changes. Do not apply destructive changes without authorization.

## 6. GitHub Actions CI/CD

The repository contains automated workflows for:

- Application testing.
- Terraform formatting and validation.
- Build packaging.
- SHA-256 checksum generation.
- Artifact publishing.
- Deployment after successful CI on the main branch.
- Manual rollback to a retained release.

The deployment workflow uses GitHub Actions and Azure OIDC authentication.

The deployment process verifies the artifact checksum, deploys the release to the Azure VM and checks application health and version information.

## 7. Deployment Verification

The deployed application is available at:

`http://20.219.54.114`

Verification endpoints:

- `/health.json`
- `/version.json`

The deployment also checks the deployed build identifier and asset version references.

## 8. Monitoring and Alerting

Monitoring configurations are maintained under `monitoring/`.

Components include:

- Prometheus for metrics collection.
- Grafana for dashboards.
- Node Exporter for VM metrics.
- Blackbox Exporter for website health checks.
- Nginx Exporter for Nginx metrics.

Five configured alert rules:

1. WebsiteDown
2. HighCPUUsage
3. HighMemoryUsage
4. HighDiskUsage
5. PrometheusTargetDown

Three Grafana dashboard exports are maintained under `monitoring/grafana/dashboards/`.

- ParcelPoint Infrastructure Monitoring.
- ParcelPoint Nginx Monitoring.
- ParcelPoint Alert Status.

The exported dashboard files use Grafana's unified dashboard resource format.

## 9. Repository Structure

```text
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

## 10. Evidence and Submission

The repository contains application code, tests, Terraform configuration, GitHub Actions workflows, deployment scripts and monitoring configurations.

Supporting evidence should include successful CI/CD runs, deployment verification, monitoring dashboards, alert notifications, failure-recovery exercises and relevant screenshots.

Do not include credentials, private keys, Terraform state files or sensitive information in the repository.
