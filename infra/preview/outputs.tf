output "namespace" {
  description = "Namespace of the preview environment."
  value       = kubernetes_namespace.preview.metadata[0].name
}

output "port_forward" {
  description = "Command to reach the preview API locally."
  value       = "kubectl port-forward svc/task-management-api 8080:8080 -n ${kubernetes_namespace.preview.metadata[0].name}"
}
