output "namespace" {
  description = "Name of the namespace created for this environment."
  value       = kubernetes_namespace.env.metadata[0].name
}
