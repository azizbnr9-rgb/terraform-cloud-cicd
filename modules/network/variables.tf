variable "name_prefix" {
  description = "Préfixe de nommage des ressources (<projet>-<environnement>)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{3,32}$", var.name_prefix))
    error_message = "name_prefix doit contenir 3 à 32 caractères : minuscules, chiffres ou tirets."
  }
}

variable "vpc_cidr" {
  description = "Bloc CIDR principal du VPC (ex. 10.20.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && tonumber(split("/", var.vpc_cidr)[1]) <= 20
    error_message = "vpc_cidr doit être un CIDR IPv4 valide de taille /20 ou plus grande."
  }
}

variable "azs" {
  description = "Zones de disponibilité utilisées (au moins deux)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2
    error_message = "Au moins deux zones de disponibilité sont requises pour la haute disponibilité."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR des sous-réseaux publics (ALB, NAT), un par zone, dans l'ordre de var.azs."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.public_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque CIDR public doit être un CIDR IPv4 valide."
  }
}

variable "app_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés applicatifs, un par zone."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.app_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque CIDR applicatif doit être un CIDR IPv4 valide."
  }
}

variable "db_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés dédiés à la base de données, un par zone."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.db_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque CIDR base de données doit être un CIDR IPv4 valide."
  }
}

variable "enable_nat_gateway" {
  description = "Crée des NAT Gateways pour la sortie Internet contrôlée des sous-réseaux applicatifs."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "true : une seule NAT Gateway partagée (économique). false : une NAT par zone (haute disponibilité)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
