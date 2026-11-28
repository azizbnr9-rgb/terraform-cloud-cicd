# Module `network`

Crée le socle réseau : VPC sur au moins deux zones, sous-réseaux publics / applicatifs / base de données, Internet Gateway, NAT Gateway(s) et tables de routage.

| Niveau | Route par défaut | Contenu |
|---|---|---|
| Public | Internet Gateway | ALB, NAT Gateway |
| App (privé) | NAT Gateway de la zone (ou NAT unique) | Instances EC2 de l'Auto Scaling Group |
| DB (privé isolé) | Aucune | RDS |

Le groupe de sécurité par défaut du VPC est vidé de ses règles.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `vpc_cidr` | string | — | CIDR du VPC (/20 ou plus grand) |
| `azs` | list(string) | — | Zones (≥ 2) |
| `public_subnet_cidrs` | list(string) | — | Un CIDR par zone |
| `app_subnet_cidrs` | list(string) | — | Un CIDR par zone |
| `db_subnet_cidrs` | list(string) | — | Un CIDR par zone |
| `enable_nat_gateway` | bool | `true` | Sortie Internet des instances privées |
| `single_nat_gateway` | bool | `true` | Une NAT partagée (dev/test) ou une par zone (prod) |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`vpc_id`, `vpc_cidr`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `nat_gateway_public_ips`.

## Exemple

```hcl
module "network" {
  source              = "../../modules/network"
  name_prefix         = "cloud5-dev"
  vpc_cidr            = "10.20.0.0/16"
  azs                 = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
  app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
  db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
  single_nat_gateway  = true
}
```
