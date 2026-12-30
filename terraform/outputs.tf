output "instance_id" {
  value = aws_instance.vpn.id
}

output "public_ip" {
  value = aws_eip.vpn.public_ip
}

output "region" {
  value = var.aws_region
}

output "wireguard_port" {
  value = var.wireguard_port
}
