# ParcelPoint Grafana Monitoring

This directory contains exported Grafana dashboard configurations
from the ParcelPoint monitoring environment.

## Exported dashboards

| File | Dashboard | Panels |
|---|---|---:|
| dashboards/adgshc2.json | ParcelPoint – Infrastructure Monitoring | 8 |
| dashboards/ad2bnm6.json | ParcelPoint – Nginx Monitoring | 7 |
| dashboards/adwtmzw.json | ParcelPoint Alert Status | 4 |

## Export format

The dashboard files use Grafana's unified dashboard resource format
(`dashboard.grafana.app/v2`).

These are configuration snapshots exported from the live Grafana
database. They are retained for project documentation, backup and
future restoration work.

They have not been converted into traditional Grafana dashboard
provisioning JSON files.

## Validation

Each exported JSON file was parsed successfully using Python's
JSON parser. The dashboard titles and panel counts were verified.

## Related monitoring configuration

- `../prometheus.yml` - Prometheus scrape configuration
- `../alert_rules.yml` - Prometheus alert rules
- `../blackbox.yml` - Blackbox exporter configuration
