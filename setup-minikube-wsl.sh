#!/bin/bash
# ============================================================
#  Docker + Minikube full setup for WSL2 (Ubuntu/Debian)
# ============================================================
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# ── Detect distro ────────────────────────────────────────────
if ! grep -qiE "ubuntu|debian" /etc/os-release 2>/dev/null; then
  error "This script supports Ubuntu/Debian only. Adjust package commands for other distros."
fi

info "Starting full Docker + Minikube setup on WSL2..."

# ── 1. System update ─────────────────────────────────────────
info "Updating system packages..."
sudo apt-get update -y && sudo apt-get upgrade -y

# ── 2. Install prerequisites ─────────────────────────────────
info "Installing prerequisites..."
sudo apt-get install -y \
  ca-certificates curl gnupg lsb-release \
  apt-transport-https software-properties-common \
  conntrack socat git wget unzip

# ── 3. Install Docker ────────────────────────────────────────
if command -v docker &>/dev/null; then
  warn "Docker already installed: $(docker --version). Skipping."
else
  info "Installing Docker..."
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  sudo chmod a+r /etc/apt/keyrings/docker.gpg

  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

  sudo apt-get update -y
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io \
    docker-buildx-plugin docker-compose-plugin
fi

# ── 4. Docker: add user to group & start service ─────────────
info "Configuring Docker..."
sudo usermod -aG docker "$USER"

# WSL2 doesn't use systemd by default — start dockerd manually if needed
if ! pgrep dockerd &>/dev/null; then
  if command -v systemctl &>/dev/null && systemctl is-active --quiet docker 2>/dev/null; then
    info "Docker service already running via systemd."
  else
    info "Starting Docker daemon (non-systemd WSL mode)..."
    sudo service docker start || sudo dockerd &>/tmp/dockerd.log &
    sleep 3
  fi
fi

docker info &>/dev/null || error "Docker daemon not responding. Check /tmp/dockerd.log"
info "Docker is running: $(docker --version)"

# ── 5. Install kubectl ───────────────────────────────────────
if command -v kubectl &>/dev/null; then
  warn "kubectl already installed: $(kubectl version --client --short 2>/dev/null). Skipping."
else
  info "Installing kubectl..."
  KUBE_VERSION=$(curl -sL https://dl.k8s.io/release/stable.txt)
  curl -fsSL "https://dl.k8s.io/release/${KUBE_VERSION}/bin/linux/amd64/kubectl" \
    -o /tmp/kubectl
  sudo install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl
  info "kubectl installed: $(kubectl version --client --short 2>/dev/null)"
fi

# ── 6. Install Minikube ──────────────────────────────────────
if command -v minikube &>/dev/null; then
  warn "Minikube already installed: $(minikube version --short). Skipping."
else
  info "Installing Minikube..."
  curl -fsSL https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64 \
    -o /tmp/minikube
  sudo install -o root -g root -m 0755 /tmp/minikube /usr/local/bin/minikube
  info "Minikube installed: $(minikube version --short)"
fi

# ── 7. Configure Minikube to use Docker driver ───────────────
info "Setting Minikube driver to Docker..."
minikube config set driver docker

# ── 8. Start Minikube ────────────────────────────────────────
info "Starting Minikube cluster (this may take a few minutes)..."
# newgrp trick: apply docker group without logout
sg docker -c "minikube start --driver=docker --container-runtime=docker"

# ── 9. Verify ────────────────────────────────────────────────
info "Verifying cluster..."
sg docker -c "minikube status"
sg docker -c "kubectl get nodes"

# ── 10. Optional: enable useful addons ───────────────────────
info "Enabling Minikube addons: metrics-server, dashboard..."
sg docker -c "minikube addons enable metrics-server"
sg docker -c "minikube addons enable dashboard"

echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${GREEN}  Setup complete! Minikube is running on WSL2.${NC}"
echo -e "${GREEN}============================================================${NC}"
echo ""
echo "  Useful commands:"
echo "    minikube status          — check cluster status"
echo "    minikube dashboard       — open K8s dashboard in browser"
echo "    kubectl get pods -A      — list all pods"
echo "    minikube stop            — stop the cluster"
echo "    minikube delete          — delete the cluster"
echo ""
echo -e "${YELLOW}NOTE: If Docker commands fail, run: newgrp docker${NC}"
echo -e "${YELLOW}      or open a new terminal for group changes to take effect.${NC}"
