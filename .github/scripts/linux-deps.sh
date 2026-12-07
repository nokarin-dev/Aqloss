#!/usr/bin/env bash
set -euo pipefail

profile="${1:-desktop}"

sudo apt-get update -y

case "${profile}" in
  audio)
    sudo apt-get install -y libasound2-dev libpipewire-0.3-dev libpulse-dev pkg-config
    ;;
  desktop)
    sudo apt-get install -y \
      clang cmake ninja-build pkg-config \
      libgtk-3-dev liblzma-dev libstdc++-12-dev \
      libayatana-appindicator3-dev \
      libasound2-dev libpipewire-0.3-dev libpulse-dev \
      dpkg-dev fakeroot wget file
    ;;
  *)
    echo "Unknown profile: ${profile}" >&2
    exit 1
    ;;
esac
