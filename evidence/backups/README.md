# ParcelPoint Backup and Recovery Evidence

## Backup details

- Backup file: parcelpoint-backup-20261228T214344Z.tar.gz
- Backup date: 28 December 2026
- Backup location: Azure VM and project machine
- Archive size: Approximately 219 MB
- Format: GZIP-compressed TAR archive

## Included components

- ParcelPoint website and releases
- Nginx configuration
- Prometheus configuration
- Prometheus alert rules
- Grafana configuration
- Grafana database

## Validation results

- TAR archive integrity: Passed
- Grafana database included: Verified
- SHA-256 checksum comparison: Matched
- Grafana service: Active after backup
- Nginx service: Active
- Prometheus service: Active

## SHA-256

5745bc3b42ed2f85d2637b833520861d8fc8d141d41841b5e618425d08154b3c

## Recovery evidence

The ParcelPoint website rollback script was tested successfully.
The previous release was restored and the website health endpoint returned HTTP 200.

Note: This is an application and configuration backup, not a complete VM image.
