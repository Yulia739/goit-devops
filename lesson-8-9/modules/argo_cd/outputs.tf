output "namespace" {
  description = "Kubernetes namespace Argo CD was installed into"
  value       = var.namespace
}

output "release_name" {
  description = "Helm release name of the Argo CD installation"
  value       = helm_release.argocd.name
}

output "release_status" {
  description = "Status of the Argo CD Helm release"
  value       = helm_release.argocd.status
}

output "application_name" {
  description = "Name of the Argo CD Application created for the Django app"
  value       = var.app_name
}

output "get_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Argo CD UI"
  value       = "kubectl get svc ${var.release_name}-server -n ${var.namespace} -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "get_initial_admin_password_command" {
  description = "Command to read the auto-generated initial admin password (only relevant when admin_password_bcrypt was left empty)"
  value       = "kubectl -n ${var.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}
