variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>)."
  type        = string
}

variable "force_destroy" {
  description = "Autorise la suppression du bucket même non vide (true en dev/test pour terraform destroy, false en prod)."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "Durée de conservation des journaux (préfixe logs/) avant expiration."
  type        = number
  default     = 30

  validation {
    condition     = var.log_retention_days >= 1 && var.log_retention_days <= 3650
    error_message = "log_retention_days doit être compris entre 1 et 3650."
  }
}

variable "noncurrent_version_retention_days" {
  description = "Durée de conservation des anciennes versions d'objets."
  type        = number
  default     = 30

  validation {
    condition     = var.noncurrent_version_retention_days >= 1
    error_message = "noncurrent_version_retention_days doit être supérieur ou égal à 1."
  }
}

variable "enable_alb_log_delivery" {
  description = "Ajoute la politique autorisant Elastic Load Balancing à écrire ses journaux d'accès sous logs/alb/."
  type        = bool
  default     = true
}

variable "create_bucket_with_cli" {
  description = "Crée le bucket via l'AWS CLI (contournement de la SCP AWS Academy Learner Lab sur s3:GetBucketObjectLockConfiguration)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
