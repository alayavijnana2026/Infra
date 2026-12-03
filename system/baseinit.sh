cat <<'EOF' | sudo tee -a /etc/security/limits.d/99-nofile.conf
* soft nofile 131072
* hard nofile 131072
root soft nofile 131072
root hard nofile 131072
EOF
cat <<'EOF' | sudo tee -a /etc/systemd/system.conf
[Manager]
DefaultLimitNOFILE=131072
EOF

cat <<'EOF' | sudo tee -a /etc/systemd/user.conf
[Manager]
DefaultLimitNOFILE=131072
EOF
sudo systemctl daemon-reexec
sudo sysctl -p /etc/sysctl.d/99-file-max.conf
cat <<'EOF' | sudo tee -a /etc/sysctl.d/99-cdn-net.conf
net.core.somaxconn = 32768
net.ipv4.tcp_max_syn_backlog = 16384
net.core.netdev_max_backlog = 16384
net.ipv4.ip_local_port_range = 1024 65535
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_max_orphans = 65536
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
EOF
sudo sysctl -p /etc/sysctl.d/99-cdn-net.conf