variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>). 26 caractères max (limite des noms ALB/TG)."
  type        = string

  validation {
    condition     = length(var.name_prefix) <= 26
    error_message = "name_prefix doit faire 26 caractères au plus (limite de 32 des noms ALB/Target Group)."
  }
}

variable "vpc_id" {
  description = "Identifiant du VPC."
  type        = string
}

variable "public_subnet_ids" {
  description = "Sous-réseaux publics (au moins deux zones) accueillant l'ALB."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "Un ALB exige au moins deux sous-réseaux dans deux zones différentes."
  }
}

variable "security_group_id" {
  description = "Security Group de l'ALB."
  type        = string
}

variable "app_port" {
  description = "Port HTTP des instances cibles."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Chemin HTTP vérifié par le Target Group."
  type        = string
  default     = "/health"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path doit commencer par /."
  }
}

variable "certificate_arn" {
  description = "ARN d'un certificat ACM. S'il est fourni, un listener HTTPS est créé et HTTP redirige vers HTTPS."
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Protection contre la suppression de l'ALB (recommandée en prod)."
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "Bucket S3 de destination des journaux d'accès (null pour désactiver)."
  type        = string
  default     = null
}

variable "access_logs_prefix" {
  description = "Préfixe des journaux d'accès dans le bucket."
  type        = string
  default     = "logs/alb"
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
