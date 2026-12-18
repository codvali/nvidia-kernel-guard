# nvidia-kernel-guard

> Never lose your NVIDIA GPUs to a kernel upgrade again.

**Author / Owner:** Condei Valentin
**License:** MIT (free to use, modify and share)

---

## The problem

On Ubuntu, the NVIDIA driver is shipped as **prebuilt kernel-module
packages** — one per kernel version:

```
linux-modules-nvidia-595-open-7.0.0-44-generic
linux-modules-nvidia-595-open-7.0.0-48-generic   <- new package!
```

When `unattended-upgrades` installs a new kernel, the matching NVIDIA
module is a **brand-new package**, not an upgrade — so it is **not
installed automatically**. Result after reboot:

```
NVIDIA-SMI has failed because it couldn't communicate with
the NVIDIA driver.
```

The GPUs are physically there (`lspci` sees them) but every GPU
service — training, inference, compute — is dead until someone
manually installs the missing package.

## The fix

`nvidia-kernel-guard` is a ~80-line watchdog that runs **at every
boot**:

1. Does the `nvidia` module exist for the running kernel? → done.
2. Missing? → detect the driver flavor already installed on the
   machine (`nvidia-595-open`, `nvidia-580`, ...) — nothing is
   hardcoded.
3. Install `linux-modules-<flavor>-<running kernel>` and `modprobe
   nvidia`.
4. Log everything to `/var/log/nvidia-kernel-guard.log`.

Services with `Restart=always` (or anything you start later)
recover by themselves once the driver is back — no manual
intervention, no second reboot.

## Install (3 commands)

```bash
git clone https://github.com/<you>/nvidia-kernel-guard
cd nvidia-kernel-guard
sudo ./install.sh
```

Done. It runs at every boot from now on.

## Verify anytime

```bash
sudo /usr/local/sbin/nvidia-kernel-guard.sh --check
cat /var/log/nvidia-kernel-guard.log
```

## Requirements

- Ubuntu (or any distro using `linux-modules-nvidia-*` prebuilt
  packages) + `apt` + `systemd`
- NVIDIA driver installed via Ubuntu's prebuilt module packages
- Root (it installs packages and loads a kernel module)

## Not needed if

- Your machine has no NVIDIA GPU 🙂
- You installed the driver via **DKMS** (`nvidia-dkms-*`) — DKMS
  rebuilds the module automatically for each new kernel. This tool
  covers the *prebuilt* flavor, which is faster and signed for
  Secure Boot but has exactly this gap.


## Errors this fixes

If you landed here from a search, these are the exact errors:

```
NVIDIA-SMI has failed because it couldn't communicate with
the NVIDIA driver. Make sure that the latest NVIDIA driver
is installed and running.
```

```
modprobe: FATAL: Module nvidia not found in directory
/lib/modules/<new-kernel-version>
```

Typical causes: automatic kernel upgrade installed a new kernel
but the matching `linux-modules-nvidia-*` package for it was
never installed. This tool prevents that from ever happening again.

## How it was born

Developed for a production ML box (2× RTX 3060, continuous model
training) after a routine kernel update silently killed both GPUs
overnight. Now the machine heals itself.

## Files

| file | role |
|---|---|
| `nvidia-kernel-guard.sh` | the watchdog (installs to `/usr/local/sbin/`) |
| `nvidia-kernel-guard.service` | systemd oneshot, runs at boot |
| `install.sh` | one-shot installer |

## Prior art / honesty

The general problem is well known; DKMS is the classic alternative
solution. This tool's contribution is the **boot-time safety net for
the prebuilt-package flavor** — zero dependencies, ~80 lines,
self-configuring.

---

Made with ❤ in Romania — MIT, free forever.
