# ---------------------------------------------------------------------------
# Identification
# ---------------------------------------------------------------------------
variable "aws_region" {
  description = "Région de déploiement."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region doit être un code de région AWS (ex. us-east-1)."
  }
}

variable "project_name" {
  description = "Préfixe de nommage du projet."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.project_name))
    error_message = "project_name : 3 à 12 caractères minuscules/chiffres, commençant par une lettre."
  }
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "owner" {
  description = "Responsable des ressources (tag Owner)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner ne peut pas être vide."
  }
}

# ---------------------------------------------------------------------------
# Réseau
# ---------------------------------------------------------------------------
variable "vpc_cidr" {
  description = "Bloc réseau principal."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr doit être un CIDR IPv4 valide."
  }
}

variable "az_count" {
  description = "Nombre de zones de disponibilité utilisées."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count doit valoir 2 ou 3."
  }
}

variable "public_subnet_cidrs" {
  description = "Sous-réseaux publics (ALB, NAT), un par zone."
  type        = list(string)
}

variable "app_subnet_cidrs" {
  description = "Sous-réseaux privés applicatifs, un par zone."
  type        = list(string)
}

variable "db_subnet_cidrs" {
  description = "Sous-réseaux privés base de données, un par zone."
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "Une seule NAT Gateway (true, économique) ou une par zone (false, haute disponibilité)."
  type        = bool
  default     = true
}

variable "alb_ingress_cidrs" {
  description = "Sources autorisées à joindre l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "Certificat ACM pour HTTPS (null : HTTP seulement)."
  type        = string
  default     = null
}

# ---------------------------------------------------------------------------
# Calcul
# ---------------------------------------------------------------------------
variable "instance_type" {
  description = "Type d'instance."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "max_size doit être supérieur ou égal à min_size."
  }
}

variable "create_iam_role" {
  description = "Créer le rôle IAM des instances (false dans AWS Academy Learner Lab)."
  type        = bool
  default     = false
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant si create_iam_role = false."
  type        = string
  default     = "LabInstanceProfile"
}

# ---------------------------------------------------------------------------
# Base de données
# ---------------------------------------------------------------------------
variable "db_instance_class" {
  description = "Classe RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ."
  type        = bool
  default     = false
}

variable "db_backup_retention_period" {
  description = "Jours de conservation des sauvegardes RDS."
  type        = number
  default     = 1
}

variable "db_deletion_protection" {
  description = "Protection contre la suppression de la base."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Stockage / protection
# ---------------------------------------------------------------------------
variable "force_destroy_bucket" {
  description = "Vider le bucket applicatif lors d'un destroy."
  type        = bool
  default     = true
}

variable "create_buckets_with_cli" {
  description = "Crée les buckets via l'AWS CLI (true sur AWS Academy Learner Lab, SCP S3)."
  type        = bool
  default     = false
}

variable "alb_deletion_protection" {
  description = "Protection contre la suppression de l'ALB."
  type        = bool
  default     = false
}
