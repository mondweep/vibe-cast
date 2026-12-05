#!/bin/bash
curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/runner > /usr/local/bin/runner.sh
chmod 755 /usr/local/bin/runner.sh
cat > /etc/systemd/system/runner.service <<U
[Unit]
After=network-online.target
[Service]
ExecStart=/usr/local/bin/runner.sh
Restart=always
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload; systemctl enable --now runner.service
