# Intentionally has no default: the profile must be chosen explicitly.
variable "aws_profile" {
  description = "AWS CLI profile used to deploy"
  type        = string
}

variable "aws_region" {
  description = "AWS region where the VPN exits to the internet"
  type        = string
  default     = "sa-east-1"
}

variable "name" {
  description = "Name used for resources and tags"
  type        = string
  default     = "quickvpn"
}

variable "instance_type" {
  description = "ARM64 EC2 instance type"
  type        = string
  default     = "t4g.micro"
}

variable "wireguard_port" {
  description = "UDP port WireGuard listens on"
  type        = number
  default     = 51820
}

variable "wireguard_allowed_cidr" {
  description = "IPv4 range allowed to reach the WireGuard port"
  type        = string
  default     = "0.0.0.0/0"
}

variable "client_public_key_file" {
  description = "Path to the WireGuard client public key, relative to this directory"
  type        = string
  default     = "../secrets/client.pub"
}
