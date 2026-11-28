output "alb_security_group_id" {
  description = "Security Group de l'ALB."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Security Group des instances applicatives."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "Security Group de la base de données."
  value       = aws_security_group.db.id
}

output "instance_profile_name" {
  description = "Profil d'instance IAM à associer aux instances (créé ou existant)."
  value       = var.create_iam_role ? aws_iam_instance_profile.app[0].name : var.existing_instance_profile_name
}

output "iam_role_created" {
  description = "Indique si le rôle IAM au moindre privilège a été créé par ce module."
  value       = var.create_iam_role
}
