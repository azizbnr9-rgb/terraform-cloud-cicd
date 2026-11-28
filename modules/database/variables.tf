variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>)."
  type        = string
}

variable "db_subnet_ids" {
  description = "Sous-réseaux privés dédiés à la base (au moins deux zones)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "Un DB subnet group RDS exige au moins deux sous-réseaux dans deux zones."
  }
}

variable "security_group_id" {
  description = "Security Group de la base de données."
  type        = string
}

variable "engine_version" {
  description = "Version majeure de PostgreSQL."
  type        = string
  default     = "16"

  validation {
    condition     = contains(["15", "16", "17"], var.engine_version)
    error_message = "engine_version doit valoir 15, 16 ou 17."
  }
}

variable "db_instance_class" {
  description = "Classe d'instance RDS."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = can(regex("^db\\.(t3|t4g)\\.(micro|small|medium)$", var.db_instance_class))
    error_message = "db_instance_class est limité à db.t3/db.t4g micro, small ou medium (maîtrise des coûts)."
  }
}

variable "allocated_storage" {
  description = "Stockage alloué (Gio)."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && var.allocated_storage <= 100
    error_message = "allocated_storage doit être compris entre 20 et 100 Gio."
  }
}

variable "db_name" {
  description = "Nom de la base créée à l'initialisation."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{0,62}$", var.db_name))
    error_message = "db_name doit commencer par une lettre minuscule (lettres, chiffres, _)."
  }
}

variable "master_username" {
  description = "Identifiant administrateur (le mot de passe est généré et stocké par AWS Secrets Manager)."
  type        = string
  default     = "dbadmin"

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{0,15}$", var.master_username)) && !contains(["admin", "postgres", "rdsadmin"], var.master_username)
    error_message = "master_username : 1 à 16 caractères, commence par une lettre, mot réservé interdit."
  }
}

variable "multi_az" {
  description = "Déploiement Multi-AZ (instance de secours synchrone dans une autre zone)."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Jours de conservation des sauvegardes automatiques (0 désactive)."
  type        = number
  default     = 1

  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "backup_retention_period doit être compris entre 0 et 35."
  }
}

variable "deletion_protection" {
  description = "Protection contre la suppression (recommandée en prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Ne pas créer d'instantané final à la suppression (dev/test)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
