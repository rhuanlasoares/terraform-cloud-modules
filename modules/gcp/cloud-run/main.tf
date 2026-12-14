# 1. Serviços Cloud Run v2
resource "google_cloud_run_v2_service" "this" {
  for_each = local.services

  project              = each.value.project_id
  location             = each.value.location
  name                 = each.value.name
  description          = each.value.description
  ingress              = each.value.ingress
  default_uri_disabled = each.value.default_uri_disabled
  invoker_iam_disabled = each.value.invoker_iam_disabled
  deletion_protection  = each.value.deletion_protection
  labels               = each.value.labels

  template {
    service_account                  = each.value.service_account
    execution_environment            = each.value.execution_environment
    timeout                          = each.value.timeout
    max_instance_request_concurrency = each.value.max_instance_request_concurrency

    scaling {
      min_instance_count = each.value.scaling.min_instance_count
      max_instance_count = each.value.scaling.max_instance_count
    }

    dynamic "vpc_access" {
      for_each = each.value.vpc_access != null ? [each.value.vpc_access] : []
      content {
        egress    = vpc_access.value.egress
        connector = vpc_access.value.connector

        dynamic "network_interfaces" {
          for_each = vpc_access.value.network != null ? [vpc_access.value] : []
          content {
            network    = network_interfaces.value.network
            subnetwork = network_interfaces.value.subnetwork
            tags       = length(network_interfaces.value.tags) > 0 ? network_interfaces.value.tags : null
          }
        }
      }
    }

    dynamic "containers" {
      for_each = each.value.containers
      content {
        name    = containers.key
        image   = containers.value.image
        command = containers.value.command
        args    = containers.value.args

        dynamic "ports" {
          for_each = containers.value.port != null ? [containers.value.port] : []
          content {
            container_port = ports.value
          }
        }

        resources {
          limits = {
            cpu    = containers.value.cpu
            memory = containers.value.memory
          }
          cpu_idle          = containers.value.cpu_idle
          startup_cpu_boost = containers.value.startup_cpu_boost
        }

        dynamic "env" {
          for_each = containers.value.env
          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = containers.value.secret_env
          content {
            name = env.key
            value_source {
              secret_key_ref {
                secret  = env.value.secret
                version = env.value.version
              }
            }
          }
        }

        dynamic "startup_probe" {
          for_each = containers.value.startup_probe != null ? [containers.value.startup_probe] : []
          content {
            initial_delay_seconds = startup_probe.value.initial_delay_seconds
            timeout_seconds       = startup_probe.value.timeout_seconds
            period_seconds        = startup_probe.value.period_seconds
            failure_threshold     = startup_probe.value.failure_threshold

            http_get {
              path = startup_probe.value.path
              port = coalesce(startup_probe.value.port, containers.value.port)
            }
          }
        }

        dynamic "liveness_probe" {
          for_each = containers.value.liveness_probe != null ? [containers.value.liveness_probe] : []
          content {
            initial_delay_seconds = liveness_probe.value.initial_delay_seconds
            timeout_seconds       = liveness_probe.value.timeout_seconds
            period_seconds        = liveness_probe.value.period_seconds
            failure_threshold     = liveness_probe.value.failure_threshold

            http_get {
              path = liveness_probe.value.path
              port = coalesce(liveness_probe.value.port, containers.value.port)
            }
          }
        }
      }
    }
  }
}

# 2. Permissões IAM aditivas de invocação sobre cada serviço Cloud Run
resource "google_cloud_run_v2_service_iam_member" "this" {
  for_each = local.iam_invokers

  project  = google_cloud_run_v2_service.this[each.value.svc_key].project
  location = google_cloud_run_v2_service.this[each.value.svc_key].location
  name     = google_cloud_run_v2_service.this[each.value.svc_key].name
  role     = each.value.role
  member   = each.value.member

  dynamic "condition" {
    for_each = each.value.condition != null ? [each.value.condition] : []
    content {
      title       = condition.value.title
      description = condition.value.description
      expression  = condition.value.expression
    }
  }
}
