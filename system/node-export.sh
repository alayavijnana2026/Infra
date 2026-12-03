#!/bin/bash
# run GH_PROXY="https://ghproxy.net" bash install.sh 1.13.1
set -e

VERSION="${1:-1.11.1}"
USER="node_exporter"
INSTALL_DIR="/usr/local/node_exporter"
BIN_PATH="/usr/local/bin/node_exporter"
GH_PROXY="${GH_PROXY:-https://gh-proxy.com}"
GH_PROXY="${GH_PROXY%/}"
GITHUB_URL="https://github.com/prometheus/node_exporter/releases/download/v${VERSION}/node_exporter-${VERSION}.linux-amd64.tar.gz"


echo "==> 检测节点地理位置"
COUNTRY=$(curl -fsSL --max-time 3 https://ipinfo.io/country 2>/dev/null | tr -d '[:space:]' || true)
if [ -z "$COUNTRY" ]; then
  COUNTRY=$(curl -fsSL --max-time 3 http://ip-api.com/line?fields=countryCode 2>/dev/null | tr -d '[:space:]' || true)
fi

if [ "$COUNTRY" = "CN" ]; then
  DOWNLOAD_URL="${GH_PROXY}/${GITHUB_URL}"
  echo "==> 检测到中国节点 (CN)，使用代理加速: ${DOWNLOAD_URL}"
else
  DOWNLOAD_URL="${GITHUB_URL}"
  echo "==> 检测到非中国节点 (${COUNTRY:-未知})，使用 GitHub 源地址: ${DOWNLOAD_URL}"
fi

echo "==> 创建用户"
if ! id "$USER" &>/dev/null; then
  useradd --system --no-create-home --shell /usr/sbin/nologin $USER
fi

# curl -Lks4 https://github.com/prometheus/node_exporter/releases/download/v${VERSION}/node_exporter-${VERSION}.linux-amd64.tar.gz | tar xz -C /usr/local/
# cp /usr/local/node_exporter-${VERSION}.linux-amd64/node_exporter $BIN_PATH
# curl -O https://gh-proxy.com/https://github.com/prometheus/node_exporter/releases/download/v1.13.1/node_exporter-1.13.1.linux-amd64.tar.gz
curl -fLks4 "${DOWNLOAD_URL}" -o /tmp/node_exporter.tar.gz \
  && tar -xzf /tmp/node_exporter.tar.gz -C /usr/local/ 
  # && rm -f /tmp/node_exporter.tar.gz
cp /usr/local/node_exporter-${VERSION}.linux-amd64/node_exporter $BIN_PATH
chmod +x $BIN_PATH

echo "==> 创建 systemd service"
mkdir -p /var/lib/node_exporter/textfile_collector

cat >/etc/systemd/system/node_exporter.service <<EOF
[Unit]
Description=Prometheus Node Exporter
After=network.target

[Service]
User=${USER}
Group=${USER}
Type=simple
ExecStart=${BIN_PATH} \
  --path.procfs=/proc \
  --path.sysfs=/sys \
  --collector.filesystem.mount-points-exclude="^/(sys|proc|dev|host|etc)($|/)" \
  --collector.textfile.directory=/var/lib/node_exporter/textfile_collector

MemoryHigh=128M
MemoryMax=256M

CPUQuota=20%

Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

echo "==> 启动服务"
systemctl daemon-reload
systemctl enable node_exporter
systemctl restart node_exporter

echo "==> 状态检查"
systemctl status node_exporter --no-pager