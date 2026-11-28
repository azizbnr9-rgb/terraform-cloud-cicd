# Module `load-balancer`

Application Load Balancer public, Target Group et listeners.

- ALB dans les sous-réseaux publics de deux zones, `drop_invalid_header_fields` activé.
- Target Group HTTP avec health check sur `health_check_path` (`/health`, code 200, seuils 2/2, toutes les 15 s).
- Listener HTTP : `forward` vers le Target Group ; si `certificate_arn` est fourni, redirection 301 vers HTTPS et listener 443 en TLS 1.2/1.3.
- Journaux d'accès optionnels vers le bucket du module `storage`.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe (≤ 26 caractères) |
| `vpc_id` | string | — | VPC |
| `public_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux publics |
| `security_group_id` | string | — | SG de l'ALB |
| `app_port` | number | `80` | Port des cibles |
| `health_check_path` | string | `/health` | Chemin de santé |
| `certificate_arn` | string | `null` | Certificat ACM (active HTTPS) |
| `deletion_protection` | bool | `false` | Protection suppression |
| `access_logs_bucket` | string | `null` | Bucket des journaux |
| `access_logs_prefix` | string | `logs/alb` | Préfixe des journaux |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`alb_dns_name`, `alb_url`, `alb_arn`, `alb_arn_suffix`, `target_group_arn`, `target_group_arn_suffix`.

## Exemple

```hcl
module "load_balancer" {
  source             = "../../modules/load-balancer"
  name_prefix        = "cloud5-dev"
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  security_group_id  = module.security.alb_security_group_id
  access_logs_bucket = module.storage.bucket_id
}
```
