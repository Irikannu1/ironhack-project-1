# Use the deployment EC2 key pairs created in AWS. Keep private PEM files local and never commit them.
data "aws_key_pair" "web_server" {
  key_name = "votingapp-web-20261218"
}

data "aws_key_pair" "data_server" {
  key_name = "votingapp-data-20261218"
}

data "aws_key_pair" "worker_server" {
  key_name = "votingapp-worker-20261218"
}
