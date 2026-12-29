#!/usr/bin/env bash
set -Eeuo pipefail

LOG_FILE="/var/log/parcelpoint-bootstrap.log"
mkdir -p /var/log
exec > >(tee -a "$LOG_FILE") 2>&1

echo "Starting ParcelPoint VM bootstrap: $(date -Is)"

if [[ "$(id -u)" -ne 0 ]]; then
    echo "ERROR: Bootstrap must run as root."
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

# 1. Install basic utilities and Nginx
apt-get update

apt-get install -y \
    ca-certificates \
    curl \
    wget \
    gnupg \
    lsb-release \
    software-properties-common \
    unzip \
    nginx

# 2. Enable Ubuntu Universe repository
add-apt-repository -y universe
apt-get update

# 3. Install Prometheus and exporters
apt-get install -y \
    prometheus \
    prometheus-node-exporter \
    prometheus-blackbox-exporter

# 4. Install Azure CLI using Microsoft's installer
curl -fsSL https://aka.ms/InstallAzureCLIDeb \
    -o /tmp/install-azure-cli.sh

bash /tmp/install-azure-cli.sh
rm -f /tmp/install-azure-cli.sh

# 5. Add the official Grafana repository
install -d -m 0755 /etc/apt/keyrings

curl -fsSL https://apt.grafana.com/gpg-full.key \
    -o /etc/apt/keyrings/grafana.asc

chmod 644 /etc/apt/keyrings/grafana.asc

echo "deb [signed-by=/etc/apt/keyrings/grafana.asc] https://apt.grafana.com stable main" \
    > /etc/apt/sources.list.d/grafana.list

apt-get update
apt-get install -y grafana

# 6. Create application deployment directories
install -d -m 0755 /var/www/parcelpoint/releases

# Nginx serves the active release created by the deployment script.
cat > /etc/nginx/sites-available/parcelpoint <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    server_name _;

    root /var/www/parcelpoint/current;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location = /health.json {
        add_header Cache-Control "no-store" always;
        try_files $uri =404;
    }

    location = /version.json {
        add_header Cache-Control "no-store" always;
        try_files $uri =404;
    }
}
NGINX

rm -f /etc/nginx/sites-enabled/default

ln -sfn /etc/nginx/sites-available/parcelpoint \
    /etc/nginx/sites-enabled/parcelpoint

# 7. Configure Blackbox Exporter
cat > /etc/prometheus/blackbox.yml <<'BLACKBOX'
modules:
  http_2xx:
    prober: http
    timeout: 5s
    http:
      method: GET
      preferred_ip_protocol: ip4
BLACKBOX

chmod 644 /etc/prometheus/blackbox.yml

# 8. Configure Prometheus
cat > /etc/prometheus/prometheus.yml <<'PROMETHEUS'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

rule_files:
  - /etc/prometheus/alert_rules.yml

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets:
          - 127.0.0.1:9090

  - job_name: node
    static_configs:
      - targets:
          - 127.0.0.1:9100

  - job_name: blackbox
    metrics_path: /probe
    params:
      module:
        - http_2xx

    static_configs:
      - targets:
          - http://127.0.0.1/health.json

    relabel_configs:
      - source_labels: [__address__]
        target_label: __param_target

      - source_labels: [__param_target]
        target_label: instance

      - target_label: __address__
        replacement: 127.0.0.1:9115
PROMETHEUS

cat > /etc/prometheus/alert_rules.yml <<'ALERTS'
groups:
  - name: parcelpoint_alerts
    rules:
      - alert: WebsiteDown
        expr: probe_success{job="blackbox"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: ParcelPoint website is unavailable

      - alert: BlackboxScrapeMissing
        expr: absent(up{job="blackbox"})
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: Blackbox scrape data is missing

      - alert: PrometheusTargetDown
        expr: up == 0
        for: 1m
        labels:
          severity: warning
        annotations:
          summary: A Prometheus monitoring target is down

      - alert: HighCPUUsage
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: VM CPU usage is above 80 percent

      - alert: HighMemoryUsage
        expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: VM memory usage is above 85 percent

      - alert: HighDiskUsage
        expr: (1 - (node_filesystem_avail_bytes{mountpoint="/",fstype!=""} / node_filesystem_size_bytes{mountpoint="/",fstype!=""})) * 100 > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: VM disk usage is above 85 percent
ALERTS

chmod 644 /etc/prometheus/prometheus.yml
chmod 644 /etc/prometheus/alert_rules.yml

# 9. Keep Prometheus and exporters bound to localhost
mkdir -p /etc/systemd/system/prometheus.service.d
cat > /etc/systemd/system/prometheus.service.d/parcelpoint.conf <<'PROMETHEUS_SERVICE'
[Service]
ExecStart=
ExecStart=/usr/bin/prometheus --config.file=/etc/prometheus/prometheus.yml --storage.tsdb.path=/var/lib/prometheus/metrics2 --web.listen-address=127.0.0.1:9090
PROMETHEUS_SERVICE

mkdir -p /etc/systemd/system/prometheus-node-exporter.service.d
cat > /etc/systemd/system/prometheus-node-exporter.service.d/parcelpoint.conf <<'NODE_SERVICE'
[Service]
ExecStart=
ExecStart=/usr/bin/prometheus-node-exporter --web.listen-address=127.0.0.1:9100
NODE_SERVICE

mkdir -p /etc/systemd/system/prometheus-blackbox-exporter.service.d
cat > /etc/systemd/system/prometheus-blackbox-exporter.service.d/parcelpoint.conf <<'BLACKBOX_SERVICE'
[Service]
ExecStart=
ExecStart=/usr/bin/prometheus-blackbox-exporter --config.file=/etc/prometheus/blackbox.yml --web.listen-address=127.0.0.1:9115
BLACKBOX_SERVICE

# 10. Keep Grafana accessible only from the VM itself
mkdir -p /etc/systemd/system/grafana-server.service.d

cat > /etc/systemd/system/grafana-server.service.d/parcelpoint.conf <<'GRAFANA_SERVICE'
[Service]
Environment=GF_SERVER_HTTP_ADDR=127.0.0.1
Environment=GF_SERVER_HTTP_PORT=3000
GRAFANA_SERVICE

# 11. Validate configuration
nginx -t
promtool check config /etc/prometheus/prometheus.yml

# 12. Enable and restart all services
systemctl daemon-reload

systemctl enable nginx
systemctl enable prometheus
systemctl enable prometheus-node-exporter
systemctl enable prometheus-blackbox-exporter
systemctl enable grafana-server

systemctl restart nginx
systemctl restart prometheus
systemctl restart prometheus-node-exporter
systemctl restart prometheus-blackbox-exporter
systemctl restart grafana-server

# 13. Confirm services are running
for service in \
    nginx \
    prometheus \
    prometheus-node-exporter \
    prometheus-blackbox-exporter \
    grafana-server
do
    if ! systemctl is-active --quiet "$service"; then
        echo "ERROR: $service did not start successfully."
        systemctl status "$service" --no-pager || true
        exit 1
    fi

    echo "SUCCESS: $service is active."
done

echo "ParcelPoint VM bootstrap completed: $(date -Is)"
