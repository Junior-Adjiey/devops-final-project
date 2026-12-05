terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}

resource "kubernetes_namespace" "env" {
  metadata {
    name = var.env_name
    labels = {
      env        = var.env_name
      app        = "task-management-api"
      managed-by = "terraform"
    }
  }
}
