#!/usr/bin/env bash

set -x
set -euo pipefail

nix run https://flakehub.com/f/DeterminateSystems/secure-build/0#flakebom -- \
  --experimental-features provenance \
  --system aarch64-linux \
  --pretty
