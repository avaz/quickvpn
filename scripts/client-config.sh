#!/usr/bin/env bash
# Reads the server public key through Systems Manager and writes secrets/quickvpn.conf.
# Usage: scripts/client-config.sh <aws-profile>
set -euo pipefail
cd "$(dirname "$0")/.."

export AWS_PROFILE=${1:?usage: scripts/client-config.sh <aws-profile>}
AWS_REGION=$(terraform -chdir=terraform output -raw region)
export AWS_REGION
instance_id=$(terraform -chdir=terraform output -raw instance_id)
public_ip=$(terraform -chdir=terraform output -raw public_ip)
port=$(terraform -chdir=terraform output -raw wireguard_port)

echo "Waiting for $instance_id to register with Systems Manager..."
status=""
for _ in {1..30}; do
  status=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$instance_id" \
    --query 'InstanceInformationList[0].PingStatus' --output text)
  [[ $status == Online ]] && break
  sleep 10
done
if [[ $status != Online ]]; then
  echo "Instance did not come online in Systems Manager" >&2
  exit 1
fi

command_id=$(aws ssm send-command \
  --instance-ids "$instance_id" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["cloud-init status --wait >/dev/null; systemctl is-active --quiet wg-quick@wg0 && cat /etc/wireguard/server.pub"]' \
  --query Command.CommandId --output text)

for _ in {1..60}; do
  sleep 5
  status=$(aws ssm get-command-invocation \
    --command-id "$command_id" --instance-id "$instance_id" \
    --query Status --output text)
  [[ $status == Pending || $status == InProgress || $status == Delayed ]] || break
done
if [[ $status != Success ]]; then
  echo "WireGuard is not running on the server (command status: $status)" >&2
  exit 1
fi

server_public_key=$(aws ssm get-command-invocation \
  --command-id "$command_id" --instance-id "$instance_id" \
  --query StandardOutputContent --output text | tr -d '[:space:]')

# ::/0 sends IPv6 into the tunnel, where the server drops it, so it cannot leak.
umask 077
cat > secrets/quickvpn.conf <<EOF
[Interface]
PrivateKey = $(cat secrets/client.key)
Address = 10.8.0.2/32, fd80:8::2/128
DNS = 1.1.1.1, 1.0.0.1
MTU = 1420

[Peer]
PublicKey = $server_public_key
Endpoint = $public_ip:$port
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
EOF

echo "Wrote secrets/quickvpn.conf (exit IP: $public_ip)"
