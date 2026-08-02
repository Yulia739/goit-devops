output "namespace" {
  description = "Kubernetes namespace the monitoring stack was installed into"
  value       = var.namespace
}

output "release_name" {
  description = "Helm release name of the kube-prometheus-stack installation"
  value       = helm_release.kube_prometheus_stack.name
}

output "release_status" {
  description = "Status of the kube-prometheus-stack Helm release"
  value       = helm_release.kube_prometheus_stack.status
}

output "grafana_service_name" {
  description = "Name of the Kubernetes Service exposing Grafana"
  value       = var.grafana_service_name
}

output "get_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Grafana UI"
  value       = "kubectl get svc ${var.grafana_service_name} -n ${var.namespace} -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "grafana_admin_user" {
  description = "Grafana admin username"
  value       = "admin"
}
