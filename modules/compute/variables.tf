variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>)."
  type        = string
}

variable "project_name" {
  description = "Nom du projet, affiché sur la page de démonstration."
  type        = string
}

variable "environment" {
  description = "Environnement, affiché sur la page de démonstration."
  type        = string
}

variable "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (au moins deux zones)."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "L'Auto Scaling Group doit couvrir au moins deux sous-réseaux (deux zones)."
  }
}

variable "security_group_id" {
  description = "Security Group des instances applicatives."
  type        = string
}

variable "instance_profile_name" {
  description = "Profil d'instance IAM associé aux instances."
  type        = string
}

variable "target_group_arns" {
  description = "Target Groups de l'ALB auxquels rattacher les instances."
  type        = list(string)
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^(t3|t3a|t2)\\.(nano|micro|small|medium)$", var.instance_type))
    error_message = "instance_type est limité aux familles t2/t3/t3a, tailles nano à medium (maîtrise des coûts)."
  }
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "min_size doit être au moins 2 pour résister à la panne d'une instance."
  }
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= 2 && var.max_size <= 10
    error_message = "max_size doit être compris entre 2 et 10."
  }
}

variable "desired_capacity" {
  description = "Capacité souhaitée initiale (null = min_size)."
  type        = number
  default     = null
}

variable "cpu_target_value" {
  description = "Cible d'utilisation CPU moyenne (%) de la politique de scaling."
  type        = number
  default     = 50

  validation {
    condition     = var.cpu_target_value >= 10 && var.cpu_target_value <= 90
    error_message = "cpu_target_value doit être compris entre 10 et 90."
  }
}

variable "root_volume_size" {
  description = "Taille du volume racine chiffré (Gio)."
  type        = number
  default     = 8

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 50
    error_message = "root_volume_size doit être compris entre 8 et 50 Gio."
  }
}

variable "tags" {
  description = "Tags propagés aux instances et volumes."
  type        = map(string)
  default     = {}
}
