# DONE FOR YOU: the region. verify-teardown.sh reads it from here, so set it only here.
# Add your own variables below (for example, the address that may SSH in).
variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "my_ip" {
  description = "Your public IPv4 address in CIDR /32 notation"
  type        = string
  validation {
    condition     = can(cidrhost("${var.my_ip}", 0))
    error_message = "my_ip must be an IPv4 CIDR, for example 203.0.113.10/32."
  }
}

variable "availability_zone" {
  description = "Availability zone for the subnets"
  type        = string
  default     = "us-east-1a"
}

variable "instance_types" {
  description = "EC2 instance types for each tier"
  type        = map(string)
  default = {
    web    = "t3.small"
    worker = "t3.medium"
    data   = "t3.small"
  }
}
