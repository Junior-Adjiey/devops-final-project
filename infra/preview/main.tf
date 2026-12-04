terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }

  # One state file per PR: terraform init -backend-config="path=state/pr-<n>.tfstate"
  backend "local" {}
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

locals {
  ns = "pr-${var.pr_number}"
}

resource "kubernetes_namespace" "preview" {
  metadata {
    name = local.ns
    labels = {
      purpose    = "preview"
      pr         = var.pr_number
      owner      = var.owner
      expires    = var.expires
      managed-by = "terraform"
    }
  }
}

resource "kubernetes_secret" "postgres" {
  metadata {
    name      = "postgres-secret"
    namespace = kubernetes_namespace.preview.metadata[0].name
  }
  data = {
    POSTGRES_PASSWORD = var.db_password
  }
}

resource "kubernetes_config_map" "api" {
  metadata {
    name      = "task-management-config"
    namespace = kubernetes_namespace.preview.metadata[0].name
  }
  data = {
    APP_ENV = "preview"
    DB_URL  = "jdbc:postgresql://postgres:5432/task_management"
  }
}

resource "kubernetes_deployment" "postgres" {
  metadata {
    name      = "postgres"
    namespace = kubernetes_namespace.preview.metadata[0].name
  }
  spec {
    replicas = 1
    selector {
      match_labels = { app = "postgres" }
    }
    template {
      metadata {
        labels = { app = "postgres" }
      }
      spec {
        container {
          name  = "postgres"
          image = "postgres:17"
          port {
            container_port = 5432
          }
          env {
            name  = "POSTGRES_DB"
            value = "task_management"
          }
          env {
            name  = "POSTGRES_USER"
            value = "task_user"
          }
          env {
            name = "POSTGRES_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.postgres.metadata[0].name
                key  = "POSTGRES_PASSWORD"
              }
            }
          }
          readiness_probe {
            exec {
              command = ["pg_isready", "-U", "task_user", "-d", "task_management"]
            }
            initial_delay_seconds = 10
            period_seconds        = 5
          }
          resources {
            requests = { cpu = "50m", memory = "128Mi" }
            limits   = { cpu = "250m", memory = "256Mi" }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "postgres" {
  metadata {
    name      = "postgres"
    namespace = kubernetes_namespace.preview.metadata[0].name
  }
  spec {
    selector = { app = "postgres" }
    port {
      port        = 5432
      target_port = 5432
    }
  }
}

resource "kubernetes_deployment" "api" {
  metadata {
    name      = "task-management-api"
    namespace = kubernetes_namespace.preview.metadata[0].name
    labels    = { app = "task-management-api" }
  }
  spec {
    replicas = 1
    selector {
      match_labels = { app = "task-management-api" }
    }
    template {
      metadata {
        labels = { app = "task-management-api" }
      }
      spec {
        container {
          name  = "task-management-api"
          image = var.image
          port {
            container_port = 8080
          }
          env_from {
            config_map_ref {
              name = kubernetes_config_map.api.metadata[0].name
            }
          }
          env {
            name = "POSTGRES_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.postgres.metadata[0].name
                key  = "POSTGRES_PASSWORD"
              }
            }
          }
          readiness_probe {
            http_get {
              path = "/health"
              port = 8080
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }
          liveness_probe {
            http_get {
              path = "/health"
              port = 8080
            }
            initial_delay_seconds = 60
            period_seconds        = 20
          }
          resources {
            requests = { cpu = "100m", memory = "256Mi" }
            limits   = { cpu = "500m", memory = "512Mi" }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "api" {
  metadata {
    name      = "task-management-api"
    namespace = kubernetes_namespace.preview.metadata[0].name
  }
  spec {
    type     = "ClusterIP"
    selector = { app = "task-management-api" }
    port {
      port        = 8080
      target_port = 8080
    }
  }
}
