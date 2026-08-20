variable "tenancy_ocid" {
  type        = string
  description = "The OCID of your OCI Tenancy."
}

variable "user_ocid" {
  type        = string
  description = "The OCID of your IAM user."
}

variable "fingerprint" {
  type        = string
  description = "The fingerprint of your API signing key."
}

variable "private_key_path" {
  type        = string
  description = "Path to your local OCI API private key file."
}

variable "region" {
  type        = string
  description = "OCI region (e.g., us-ashburn-1, me-jeddah-1)."
}

variable "compartment_ocid" {
  type        = string
  description = "The OCID of the compartment where resources will be created."
}