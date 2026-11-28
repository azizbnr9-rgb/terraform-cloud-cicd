output "bucket_id" {
  description = "Nom du bucket S3 (ressources, journaux, sauvegardes)."
  value       = local.bucket_id
}

output "bucket_arn" {
  description = "ARN du bucket S3."
  value       = local.bucket_arn
}

output "alb_logs_prefix" {
  description = "Préfixe sous lequel l'ALB écrit ses journaux d'accès."
  value       = local.alb_prefix
}
