output "name_servers" {
  description = "The four NS records to add at IONOS, for the hostname `api`."
  value       = aws_route53_zone.api.name_servers
}

output "endpoint" {
  description = "Where the app posts support messages."
  value       = "https://${var.domain}/v1/support"
}
