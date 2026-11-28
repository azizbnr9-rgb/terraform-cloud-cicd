output "environment" {
  description = "Environnement déployé."
  value       = var.environment
}

output "alb_url" {
  description = "URL publique de l'application."
  value       = module.load_balancer.alb_url
}

output "vpc_id" {
  description = "Identifiant du VPC."
  value       = module.network.vpc_id
}

output "availability_zones" {
  description = "Zones utilisées."
  value       = local.azs
}

output "public_subnet_ids" {
  description = "Sous-réseaux publics."
  value       = module.network.public_subnet_ids
}

output "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs."
  value       = module.network.app_subnet_ids
}

output "db_subnet_ids" {
  description = "Sous-réseaux privés base de données."
  value       = module.network.db_subnet_ids
}

output "autoscaling_group_name" {
  description = "Auto Scaling Group (tests de panne et de scaling)."
  value       = module.compute.autoscaling_group_name
}

output "target_group_arn" {
  description = "Target Group de l'ALB."
  value       = module.load_balancer.target_group_arn
}

output "db_endpoint" {
  description = "Point de terminaison privé RDS."
  value       = module.database.db_endpoint
}

output "db_address" {
  description = "Nom d'hôte privé RDS."
  value       = module.database.db_address
}

output "db_publicly_accessible" {
  description = "Doit valoir false."
  value       = module.database.publicly_accessible
}

output "db_secret_arn" {
  description = "Secret Secrets Manager des identifiants RDS."
  value       = module.database.master_user_secret_arn
}

output "app_bucket" {
  description = "Bucket S3 applicatif (ressources, journaux, sauvegardes)."
  value       = module.storage.bucket_id
}
