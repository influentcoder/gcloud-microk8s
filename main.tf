locals {
  network_name = "vpc-microk8s"
  subnet_name  = "subnet-microk8s"
}

# ----- Networking -----
resource "google_compute_network" "vpc" {
  name                    = local.network_name
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  name          = local.subnet_name
  ip_cidr_range = "10.10.0.0/24"
  region        = var.region
  network       = google_compute_network.vpc.id
}

# Allow SSH, MicroK8s API, and NodePorts only from your IP
resource "google_compute_firewall" "allow_k8s" {
  name    = "allow-microk8s-from-you"
  network = google_compute_network.vpc.name

  source_ranges = [var.your_public_ip_cidr]

  allow {
    protocol = "tcp"
    ports    = ["22", "16443", "30000-32767"]
  }

  direction = "INGRESS"
  target_tags = ["microk8s-host"]
}

# ----- Instance -----
# Ubuntu 22.04 LTS
data "google_compute_image" "ubuntu" {
  family  = "ubuntu-2204-lts"
  project = "ubuntu-os-cloud"
}

resource "google_compute_instance" "vm" {
  name         = var.vm_name
  machine_type = var.machine_type
  zone         = var.zone
  tags         = ["microk8s-host"]

  boot_disk {
    initialize_params {
      image = data.google_compute_image.ubuntu.self_link
      size  = var.boot_disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.name

    access_config {
      # Ephemeral public IP
    }
  }

  metadata = {
    # Create a default 'ubuntu' user with your SSH key (optional if you use OS Login).
    # If using OS Login instead, remove this block and enable OS Login on project/instance.
    ssh-keys = "ubuntu:${chomp(file("~/.ssh/id_rsa.pub"))}"
  }

  metadata_startup_script = <<-EOT
    #!/usr/bin/env bash
    set -euxo pipefail

    # Install dependencies and MicroK8s
    snap install microk8s --classic --channel=1.29/stable || snap install microk8s --classic

    # Add ubuntu user to microk8s group
    usermod -a -G microk8s ubuntu
    mkdir -p /home/ubuntu/.kube
    chown -R ubuntu:ubuntu /home/ubuntu/.kube

    # Wait for microk8s and enable common addons
    microk8s status --wait-ready
    microk8s enable dns storage ingress

    # Write kubeconfig for ubuntu user
    sudo -u ubuntu bash -lc "microk8s config > /home/ubuntu/.kube/config"
    chmod 600 /home/ubuntu/.kube/config
    chown ubuntu:ubuntu /home/ubuntu/.kube/config

    # Open ufw if Ubuntu enables it later (usually disabled on GCE)
    if command -v ufw >/dev/null 2>&1; then
      ufw allow 22/tcp || true
      ufw allow 16443/tcp || true
      ufw allow 30000:32767/tcp || true
    fi

    # Nice-to-have: kubectl alias
    echo 'alias k="microk8s kubectl"' >> /etc/profile.d/99-microk8s.sh
  EOT

  scheduling {
    preemptible       = false
    automatic_restart = true
    on_host_maintenance = "MIGRATE"
  }

  # Service account with minimum scopes for GCE (optional; default SA is fine)
  service_account {
    email  = null
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}

output "instance_ip" {
  value = google_compute_instance.vm.network_interface[0].access_config[0].nat_ip
}

output "ssh_hint" {
  value = "ssh ubuntu@${google_compute_instance.vm.network_interface[0].access_config[0].nat_ip}"
}

output "microk8s_api_hint" {
  value = "MicroK8s API on https://${google_compute_instance.vm.network_interface[0].access_config[0].nat_ip}:16443"
}

