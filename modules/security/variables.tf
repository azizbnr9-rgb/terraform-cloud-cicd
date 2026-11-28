variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>)."
  type        = string
}

variable "vpc_id" {
  description = "Identifiant du VPC dans lequel créer les Security Groups."
  type        = string
}

variable "alb_ingress_cidrs" {
  description = "CIDR autorisés à joindre l'ALB en HTTP/HTTPS (Internet par défaut)."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = alltrue([for c in var.alb_ingress_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque entrée de alb_ingress_cidrs doit être un CIDR IPv4 valide."
  }
}

variable "app_port" {
  description = "Port d'écoute HTTP des instances applicatives."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port doit être un port TCP valide."
  }
}

variable "db_port" {
  description = "Port de la base de données (5432 PostgreSQL, 3306 MySQL)."
  type        = number
  default     = 5432

  validation {
    condition     = contains([3306, 5432], var.db_port)
    error_message = "db_port doit valoir 5432 (PostgreSQL) ou 3306 (MySQL)."
  }
}

variable "create_iam_role" {
  description = <<-EOT
    true  : crée un rôle IAM EC2 au moindre privilège (SSM + lecture S3 du bucket applicatif).
    false : réutilise un profil d'instance existant (obligatoire dans AWS Academy Learner Lab,
            où la création de rôles IAM est interdite).
  EOT
  type        = bool
  default     = true
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant à utiliser lorsque create_iam_role = false (ex. LabInstanceProfile)."
  type        = string
  default     = null

  validation {
    condition     = var.existing_instance_profile_name == null || can(regex("^[\\w+=,.@-]{1,128}$", var.existing_instance_profile_name))
    error_message = "existing_instance_profile_name n'est pas un nom de profil IAM valide."
  }
}

variable "app_bucket_arn" {
  description = "ARN du bucket S3 applicatif que les instances peuvent lire (rôle créé uniquement)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
