#!/usr/bin/env bash
# Generates the WireGuard client key pair in secrets/.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -e secrets/client.key ]]; then
  echo "secrets/client.key already exists, keeping it" >&2
  exit 0
fi

umask 077
mkdir -p secrets
wg genkey > secrets/client.key
wg pubkey < secrets/client.key > secrets/client.pub
echo "Created secrets/client.key and secrets/client.pub"
