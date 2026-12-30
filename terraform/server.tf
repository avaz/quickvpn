data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"]
  }
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "vpn" {
  name               = "${var.name}-server"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.vpn.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "vpn" {
  name = "${var.name}-server"
  role = aws_iam_role.vpn.name
}

resource "aws_instance" "vpn" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.vpn.name

  user_data = templatefile("${path.module}/user-data.sh.tftpl", {
    client_public_key = trimspace(file("${path.module}/${var.client_public_key_file}"))
    wireguard_port    = var.wireguard_port
  })
  user_data_replace_on_change = true

  primary_network_interface {
    network_interface_id = aws_network_interface.vpn.id
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = { Name = var.name }

  # The first boot installs packages, so internet access must already work.
  depends_on = [
    aws_eip_association.vpn,
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.all,
    aws_iam_role_policy_attachment.ssm,
  ]

  lifecycle {
    # A new Ubuntu image must not replace the server and its WireGuard key.
    ignore_changes = [ami]
  }
}
