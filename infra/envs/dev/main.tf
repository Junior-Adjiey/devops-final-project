terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

variable "env_name" { type = string }

module "app_env" {
  source   = "../../modules/app-env"
  env_name = var.env_name
}

output "namespace" {
  value = module.app_env.namespace
}
