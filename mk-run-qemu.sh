#!/usr/bin/env bash

set -x
set -euo pipefail

mkdir -p /tmp/minnows-workdir

nix build --out-link /tmp/bootspec \
  '.#minnowsSystems.aarch64-linux.demo-hello-minnows.bootspec'
bootspec="$(readlink -f /tmp/bootspec)"

nix run 'https://flakehub.com/f/DeterminateSystems/minnows/*#minnows-cli' \
  -- sb gen \
    --dir /tmp/minnows-workdir/sb

nix run 'https://flakehub.com/f/DeterminateSystems/minnows/*#minnows-cli' \
  -- build-disk \
    --bootspec-path "${bootspec}" \
    --secure-boot-dir /tmp/minnows-workdir/sb

nix run 'https://flakehub.com/f/DeterminateSystems/minnows/*#minnows-cli' \
  -- run vm \
    --var-store "/tmp/minnows-workdir/sb/vars.json" \
    --disk ./disk.img
