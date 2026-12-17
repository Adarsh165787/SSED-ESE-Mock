variable "prefix" {
  description = "Unique resource name prefix for Terraform-managed containers and network"
  type        = string
  default     = "ssed-tf"
}

variable "project_label" {
  description = "Project label applied to all Docker resources"
  type        = string
  default     = "taskflow-iac-v2"
}

variable "frontend_port" {
  description = "Host port mapped to the Terraform-managed frontend Nginx container"
  type        = number
  default     = 8090
}

variable "frontend_image" {
  description = "Frontend Docker image reference"
  type        = string
  default     = "localhost:5000/ssed-frontend:1.0.0"
}

variable "backend_image" {
  description = "Backend Docker image reference"
  type        = string
  default     = "localhost:5000/ssed-backend:1.0.0"
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "postgres_user" {
  description = "PostgreSQL username"
  type        = string
  default     = "taskflow_user"
}

variable "postgres_password" {
  description = "PostgreSQL password"
  type        = string
  default     = "change_this_db_password"
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret"
  type        = string
  default     = "replace_with_a_long_random_secret"
  sensitive   = true
}
