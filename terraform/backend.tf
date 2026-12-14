terraform {
  backend "s3" {
    key        = "votingapp/terraform.tfstate"
    encrypt    = true
    use_lockfile = true
  }
}
