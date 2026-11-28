output "autoscaling_group_name" {
  description = "Nom de l'Auto Scaling Group (tests de panne et de scaling)."
  value       = aws_autoscaling_group.app.name
}

output "launch_template_id" {
  description = "Identifiant du Launch Template."
  value       = aws_launch_template.app.id
}

output "launch_template_version" {
  description = "Dernière version du Launch Template."
  value       = aws_launch_template.app.latest_version
}

output "ami_id" {
  description = "AMI Amazon Linux 2023 utilisée."
  value       = data.aws_ami.al2023.id
}
