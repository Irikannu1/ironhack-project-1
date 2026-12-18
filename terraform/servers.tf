# The three servers. Keep the web tier public and the worker and data tiers private.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "web_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_types["web"]
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web.id]
  key_name                    = data.aws_key_pair.web_server.key_name
  associate_public_ip_address = true

  root_block_device {
    encrypted = true
  }

  tags = {
    Name = "web-server"
  }
}

resource "aws_instance" "worker_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_types["worker"]
  subnet_id              = aws_subnet.worker.id
  vpc_security_group_ids = [aws_security_group.worker.id]
  key_name               = data.aws_key_pair.worker_server.key_name

  root_block_device {
    encrypted = true
  }

  tags = {
    Name = "worker-server"
  }
}

resource "aws_instance" "data_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_types["data"]
  subnet_id              = aws_subnet.data.id
  vpc_security_group_ids = [aws_security_group.data.id]
  key_name               = data.aws_key_pair.data_server.key_name

  root_block_device {
    encrypted = true
  }

  tags = {
    Name = "data-server"
  }
}
