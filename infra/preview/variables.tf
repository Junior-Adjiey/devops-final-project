variable "pr_number" {
  description = "Pull Request number, used to name the namespace (pr-<number>)."
  type        = string
}

variable "image" {
  description = "Full image reference to deploy, tagged with the commit SHA."
  type        = string
}

variable "db_password" {
  description = "PostgreSQL password of the preview database. Never commit it: pass it with TF_VAR_db_password."
  type        = string
  sensitive   = true
}

variable "owner" {
  description = "Who opened the PR, used as a cost-control tag."
  type        = string
  default     = "devops-team"
}

variable "expires" {
  description = "Date after which the preview can be deleted (YYYY-MM-DD), used as a cost-control tag."
  type        = string
}
