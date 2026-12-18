output "namespace" {
  description = "Kubernetes namespace Jenkins was installed into"
  value       = var.namespace
}

output "release_name" {
  description = "Helm release name of the Jenkins installation"
  value       = helm_release.jenkins.name
}

output "release_status" {
  description = "Status of the Jenkins Helm release"
  value       = helm_release.jenkins.status
}

output "service_name" {
  description = "Name of the Kubernetes Service exposing the Jenkins controller UI (LoadBalancer)"
  value       = var.release_name
}

output "get_url_command" {
  description = "Command to fetch the external LoadBalancer hostname for the Jenkins UI"
  value       = "kubectl get svc ${var.release_name} -n ${var.namespace} -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "admin_user" {
  description = "Jenkins admin username"
  value       = "admin"
}

output "jenkins_agent_iam_role_arn" {
  description = "ARN of the IRSA role assumed by Jenkins Kaniko agent pods to push images to ECR"
  value       = aws_iam_role.jenkins_agent.arn
}
