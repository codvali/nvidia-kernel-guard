#!/usr/bin/env bash
# install.sh — nvidia-kernel-guard (MIT, Condei Valentin)
set -euo pipefail
cd "$(dirname "$0")"
install -m 0755 nvidia-kernel-guard.sh /usr/local/sbin/nvidia-kernel-guard.sh
install -m 0644 nvidia-kernel-guard.service /etc/systemd/system/nvidia-kernel-guard.service
systemctl daemon-reload
systemctl enable --now nvidia-kernel-guard.service
echo "nvidia-kernel-guard installed and enabled."
echo "Test anytime:  sudo /usr/local/sbin/nvidia-kernel-guard.sh --check"
echo "Log:           /var/log/nvidia-kernel-guard.log"
