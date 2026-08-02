resource "kubernetes_namespace" "monitoring" {
  metadata {
    name = var.namespace
  }
}

# kube-prometheus-stack bundles Prometheus + Grafana + Alertmanager +
# kube-state-metrics + node-exporter in one chart - covers the task's
# "Prometheus, Grafana" requirement with a single, well-maintained release
# instead of wiring each component together by hand.
resource "helm_release" "kube_prometheus_stack" {
  name             = var.release_name
  repository       = var.chart_repository
  chart            = "kube-prometheus-stack"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = false
  timeout          = 600

  values = [
    templatefile("${path.module}/values.yaml", {
      grafana_admin_password = var.grafana_admin_password
      grafana_service_name   = var.grafana_service_name
    })
  ]

  depends_on = [kubernetes_namespace.monitoring]
}
