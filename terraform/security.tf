# The firewall: one security group per machine (web-server, worker-server, data-server).
resource "aws_security_group" "web" {
  name        = "votingapp-${local.student}-web"
  description = "Public voting and results"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP vote"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTP results"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "votingapp-${local.student}-web-sg" }
}

resource "aws_security_group" "worker" {
  name        = "votingapp-${local.student}-worker"
  description = "Worker tier"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "SSH from jump host"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "votingapp-${local.student}-worker-sg" }
}

resource "aws_security_group" "data" {
  name        = "votingapp-${local.student}-data"
  description = "Redis and PostgreSQL"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Redis"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id, aws_security_group.worker.id]
  }
  ingress {
    description     = "PostgreSQL"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id, aws_security_group.worker.id]
  }
  ingress {
    description     = "SSH from jump host"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "votingapp-${local.student}-data-sg" }
}
