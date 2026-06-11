# Minikube on WSL2 — Complete Setup Guide

> Docker + Minikube on Windows Subsystem for Linux, from zero to running cluster.

---

## Prerequisites

Before running the setup script, make sure the following are in place:

- Windows 10 version 2004+ or Windows 11
- WSL2 enabled (not WSL1)
- Virtualization enabled in BIOS/UEFI
- At least 4GB of RAM available

---

## Step 1 — Enable WSL2

Open **PowerShell as Administrator** and run:

```powershell
wsl --install
wsl --set-default-version 2
```

Restart your computer if prompted.

---

## Step 2 — Set Up a Non-Root User ⚠️

Minikube refuses to run as root. This is the most common setup issue — you must create and use a normal user account inside WSL.

### Check your current user

```bash
whoami
```

If this returns `root`, follow the steps below.

### Create a new user

```bash
sudo useradd -m -s /bin/bash yourname
sudo passwd yourname
sudo usermod -aG sudo yourname
sudo usermod -aG docker yourname
```

### Set the user as the WSL default

Run this in **PowerShell** (not WSL), replacing `ubuntu` with your distro name:

```powershell
ubuntu config --default-user yourname
```

To find your distro name:

```powershell
wsl --list --verbose
```

### Restart WSL

```powershell
wsl --shutdown
wsl
```

`whoami` should now return your username, not `root`.

> **⚠️ Warning:** Skipping this step will cause minikube to fail with:
> `DRV_AS_ROOT: The "docker" driver should not be used with root privileges.`

---

## Step 3 — Run the Setup Script

Copy `setup-minikube-wsl.sh` into your WSL home directory, then run:

```bash
chmod +x setup-minikube-wsl.sh
./setup-minikube-wsl.sh
```

The script will automatically install and configure:

- Docker CE (official repo)
- kubectl (latest stable)
- Minikube (latest, using Docker driver)
- Minikube addons: `metrics-server`, `dashboard`

---

## Step 4 — Verify the Installation

After the script completes:

```bash
minikube status
kubectl get nodes
```

Both should return healthy output.

If Docker commands fail in a new terminal, run:

```bash
newgrp docker
```

This applies the docker group to your current shell without needing to log out.

---

## Troubleshooting

### `DRV_AS_ROOT` error

Minikube is running as root. Follow **Step 2** to create and switch to a normal user.

### Docker permission denied

```bash
sudo usermod -aG docker $USER
newgrp docker
```

### WSL `E_UNEXPECTED` error

Run from PowerShell:

```powershell
wsl --shutdown
wsl --update
wsl
```

### Docker daemon not running

WSL2 may not use systemd. Start Docker manually:

```bash
sudo service docker start
```

### Minikube stuck starting

Delete the cluster and start fresh:

```bash
minikube delete
minikube start --driver=docker
```

---

## Useful Commands

```bash
minikube status           # check cluster health
minikube dashboard        # open Kubernetes dashboard in browser
minikube stop             # stop the cluster
minikube delete           # delete the cluster entirely
kubectl get pods -A       # list all running pods
kubectl get nodes         # list cluster nodes
docker ps                 # list running containers
```

---

*Minikube on WSL2 setup guide*