variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "vm_name" {
  description = "Compute Engine instance name"
  type        = string
  default     = "microk8s-test"
}

variable "machine_type" {
  description = "GCE machine type"
  type        = string
  default     = "e2-standard-2" # 2 vCPU, 8 GB — fine for MicroK8s testing
}

variable "boot_disk_size_gb" {
  description = "Boot disk size"
  type        = number
  default     = 40
}

variable "your_public_ip_cidr" {
  description = "Your public IP /32 for SSH and MicroK8s access"
  type        = string
  # e.g., "203.0.113.10/32"
}
