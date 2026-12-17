output "app_url" {
  description = "URL of the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_port}"
}

output "network_name" {
  description = "Docker network created by Terraform"
  value       = docker_network.tf_app_net.name
}

output "frontend_container_name" {
  description = "Name of the Terraform-managed frontend container"
  value       = docker_container.frontend.name
}
