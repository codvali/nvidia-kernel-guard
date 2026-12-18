#!/usr/bin/env bash
# nvidia-kernel-guard — NVIDIA kernel module watchdog
# Copyright (c) 2026 Condei Valentin — MIT License
#
# Ubuntu ships the NVIDIA driver as prebuilt kernel-module
# packages (linux-modules-nvidia-XXX[-open]-<kernel>).
# Automatic kernel upgrades install the new kernel, but the
# matching NVIDIA module package is a *new* package and is
# not installed automatically -> after reboot the GPUs are
# gone. This script closes that gap:
#   - runs at every boot (and on demand with --check)
#   - if the nvidia module is missing for the running kernel,
#     it installs the matching prebuilt package and loads it
#   - auto-detects the installed driver flavor (e.g.
#     nvidia-595-open, nvidia-580, ...) — nothing hardcoded

set -u

LOG="${NVKG_LOG:-/var/log/nvidia-kernel-guard.log}"
K="$(uname -r)"

log() {
    local line="$(date '+%F %T') $*"
    echo "$line" >> "$LOG" 2>/dev/null || true
    echo "$line" >&2
}

# --- already fine? ---------------------------------------------------
if modprobe -n nvidia 2>/dev/null; then
    log "OK kernel=$K module present"
    exit 0
fi

log "MISSING nvidia module for kernel $K"

# --- detect which driver family this machine uses --------------------
flavors() {
    {
        # meta-packages first (the machine's declared choice)
        dpkg -l 2>/dev/null \
          | awk '/linux-modules-nvidia-[0-9]+(-open)?-generic/ {print $2}'
        # then any per-kernel module package as fallback evidence
        dpkg -l 2>/dev/null \
          | awk '/linux-modules-nvidia-[0-9]+(-open)?-[0-9]/ {print $2}'
    } | sed -n 's/linux-modules-\(nvidia-[0-9]*\(-open\)\?\)-.*/\1/p' \
      | sort -u
}

FOUND=""
for f in $(flavors); do
    if apt-cache show "linux-modules-$f-$K" >/dev/null 2>&1; then
        FOUND="$f"; break
    fi
done

if [ -z "$FOUND" ]; then
    log "FAIL no linux-modules-nvidia-* package available for $K"
    exit 1
fi

# --- check-only mode: report but do not touch the system -------------
if [ "${1:-}" = "--check" ]; then
    log "CHECK-WOULD-INSTALL linux-modules-$FOUND-$K"
    exit 2
fi

# --- install + load ---------------------------------------------------
log "INSTALL linux-modules-$FOUND-$K"
apt-get update -qq >> "$LOG" 2>&1 || true
if apt-get install -y "linux-modules-$FOUND-$K" >> "$LOG" 2>&1 \
        && modprobe nvidia 2>> "$LOG"; then
    log "SUCCESS driver loaded for $K"
    exit 0
fi

log "FAIL install/load error — see $LOG"
exit 1
