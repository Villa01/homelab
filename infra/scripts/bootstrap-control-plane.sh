#!/usr/bin/env bash

set -euo pipefail

if ((EUID != 0)); then
  echo "Run this script as root." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl gpg runc wget

# Install containerd.

work_dir=$(mktemp -d /tmp/containerd_installation.XXXXX)
trap 'rm -rf -- "$work_dir"' EXIT
echo "Working directory: $work_dir"

echo "Downloading container d"

containerd_version='2.4.3'
tar_file_name="containerd-$containerd_version-linux-amd64.tar.gz"
sum_file_name="containerd-$containerd_version-linux-amd64.tar.gz.sha256sum"
release_url="https://github.com/containerd/containerd/releases/download/v$containerd_version"

cd "$work_dir"
wget "$release_url/$tar_file_name" --output-document="$tar_file_name"
wget "$release_url/$sum_file_name" --output-document="$sum_file_name"

sha256sum --check "$sum_file_name"

echo "Installing container d"
tar -C /usr/local -xzf "$tar_file_name"
/usr/local/bin/containerd --version

curl -fsSL "https://raw.githubusercontent.com/containerd/containerd/v${containerd_version}/containerd.service" -o containerd.service
install -D -m 0644 containerd.service /usr/local/lib/systemd/system/containerd.service

/usr/local/bin/containerd config default >config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' config.toml
grep -q 'SystemdCgroup = true' config.toml
install -D -m 0644 config.toml /etc/containerd/config.toml
systemctl daemon-reload
systemctl enable containerd
systemctl restart containerd
echo 'Containerd installed'

# Installing kubeadmin  https://v1-36.docs.kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/#installing-kubeadm-kubelet-and-kubectl
k8s_version='1.36'
echo "Installing kubelet, kubeadm, and kubectl"
install -d -m 0755 /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/v$k8s_version/deb/Release.key" |
  gpg --batch --yes --dearmor -o kubernetes-apt-keyring.gpg
install -m 0644 kubernetes-apt-keyring.gpg /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v$k8s_version/deb/ /" >/etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

systemctl enable --now kubelet
