# DONE FOR YOU: the providers and tags. Do not remove the tags: verify-teardown.sh finds your resources by them.
terraform {
  required_version = "1.17.3"

  cloud {
    organization = "Ahumanbrain"

    workspaces {
      name = "CatDogVote"
    }
  }

  required_providers {
    aws   = { source = "hashicorp/aws", version = "~> 6.0" }
    tls   = { source = "hashicorp/tls", version = "~> 4.0" }
    local = { source = "hashicorp/local", version = "~> 2.5" }
  }
}

locals {
  student = var.student
}

provider "aws" {
  region = var.region
  default_tags {
    tags = { Project = "votingapp", student = local.student } # verify-teardown.sh finds YOUR resources by these two tags
  }
}
