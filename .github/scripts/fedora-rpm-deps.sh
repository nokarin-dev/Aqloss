#!/usr/bin/env bash
set -euo pipefail

dnf install -y \
  @development-tools \
  git \
  curl \
  wget \
  unzip \
  xz \
  which \
  findutils \
  tar \
  jq \
  ca-certificates \
  clang \
  cmake \
  ninja-build \
  pkg-config \
  gtk3-devel \
  xz-devel \
  libstdc++-devel \
  libayatana-appindicator-gtk3-devel \
  alsa-lib-devel \
  pipewire-devel \
  pulseaudio-libs-devel \
  mesa-libGL-devel \
  rpm-build \
  desktop-file-utils \
  hicolor-icon-theme

required_cmds=(
  git curl wget unzip xz jq which tar
  clang cmake ninja pkg-config
  rpmbuild
)
missing=0
for cmd in "${required_cmds[@]}"; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command after dnf install: $cmd" >&2
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  exit 1
fi

if ! pkg-config --exists ayatana-appindicator3-0.1; then
  echo "pkg-config module ayatana-appindicator3-0.1 is missing" >&2
  exit 1
fi

echo "Fedora RPM build dependencies installed."
