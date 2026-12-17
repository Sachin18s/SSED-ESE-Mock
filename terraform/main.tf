terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6"
    }
  }
}
provider "docker" {}
variable "revision" {
  default = "one"
}
resource "docker_network" "app" {
  name = "ese-tf"
}
locals {
  settings = split("\n", replace(trimspace(file("${path.module}/../.env")), "\r", ""))
  images = {
    postgres = "postgres:16-alpine"
    redis    = "redis:7-alpine"
    backend  = "localhost:5000/ssed-backend:1.0.0"
    frontend = "localhost:5000/ssed-frontend:1.0.0"
  }
}
resource "docker_container" "app" {
  for_each = local.images
  name     = "ese-tf-${each.key}"
  image    = each.value
  restart  = "unless-stopped"
  env      = each.key == "backend" ? sensitive(local.settings) : each.key == "postgres" ? sensitive([for v in local.settings : v if startswith(v, "POSTGRES_")]) : []
  networks_advanced {
    name    = docker_network.app.name
    aliases = [each.key]
  }
  labels {
    label = "practice"
    value = each.key == "frontend" ? var.revision : "ese"
  }
  dynamic "ports" {
    for_each = each.key == "frontend" ? [8180] : []
    content {
      internal = 80
      external = ports.value
      ip       = "127.0.0.1"
    }
  }
  dynamic "volumes" {
    for_each = each.key == "postgres" ? [1] : []
    content {
      host_path      = abspath("${path.module}/../backend/db/init.sql")
      container_path = "/docker-entrypoint-initdb.d/init.sql"
      read_only      = true
    }
  }
}
output "app_url" {
  value = "http://127.0.0.1:8180"
}
