# quickvpn

A personal WireGuard VPN for a single computer, running on AWS EC2 and deployed with Terraform. While connected, your internet traffic exits from the AWS region you choose (São Paulo, `sa-east-1`, by default).

> [!NOTE]
> The exit IP belongs to AWS. Some sites, such as banking, streaming and lottery services, block datacenter IPs even when the country is right.

## What it creates

- A `t4g.micro` EC2 instance with Ubuntu 24.04, an 8 GB encrypted disk and a fixed public IP
- A dedicated VPC where only the WireGuard port (UDP 51820) is open
- An IAM role for admin access through AWS Systems Manager, so SSH isn't needed

These resources cost money for as long as they exist, even when you aren't connected. Outbound traffic can cost extra.

## Requirements

- [Nix](https://nixos.org/download/) with flakes enabled, which provides Terraform and the WireGuard tools
- [AWS CLI](https://aws.amazon.com/cli/) with a profile that can manage EC2, VPC and IAM, and use Systems Manager
- [WireGuard app](https://www.wireguard.com/install/) on your computer
- Optional: [direnv](https://direnv.net/), to load the environment automatically after running `direnv allow`

## Deploy

Run everything from the project folder, replacing `<profile>` with your AWS CLI profile.

```bash
nix develop

# Create your WireGuard keys (existing keys are kept)
scripts/client-keys.sh

# Create the server
terraform -chdir=terraform init
terraform -chdir=terraform apply -var aws_profile=<profile>

# Wait for the server and write secrets/quickvpn.conf
scripts/client-config.sh <profile>
```

## Connect

1. In the WireGuard app, choose **Import tunnel(s) from file** and select `secrets/quickvpn.conf`.
2. Activate the tunnel.
3. Check that it works:

   ```bash
   curl -4 https://ifconfig.me                # shows the server's IP
   curl -6 --max-time 5 https://ifconfig.me   # fails, because IPv6 is blocked
   ```

DNS goes through the tunnel to Cloudflare (`1.1.1.1`). There is no kill switch: when you deactivate the tunnel, traffic returns to your normal connection.

## Options

Pass these to `terraform apply` with `-var name=value`, and use the same values for `destroy`.

| Variable | Default | Description |
|---|---|---|
| `aws_profile` | none, required | AWS CLI profile |
| `aws_region` | `sa-east-1` | Region where traffic exits |
| `instance_type` | `t4g.micro` | ARM64 instance type |
| `wireguard_port` | `51820` | WireGuard UDP port |
| `wireguard_allowed_cidr` | `0.0.0.0/0` | IPv4 range allowed to connect |

To change region, destroy the existing server first. If you change the port or your WireGuard keys, the server is replaced, so run `scripts/client-config.sh` again and import the new file.

## Destroy

Deactivate the tunnel first, or you will lose your connection partway through.

```bash
terraform -chdir=terraform destroy -var aws_profile=<profile>
```

A new deployment gets a new IP and server key, so import the new `secrets/quickvpn.conf` each time.

## Files to protect

Git ignores both of these:

- `secrets/` contains your private key and client configuration. Anyone with these can use your VPN.
- `terraform/terraform.tfstate` is how Terraform tracks what it created. Don't delete it while the server exists.

## License

[MIT](LICENSE)
