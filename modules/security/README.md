# Module `security`

Security Groups en chaîne et identité IAM des instances.

```
Internet --80/443--> [alb-sg] --app_port--> [app-sg] --db_port--> [db-sg]
```

- `alb-sg` : HTTP/HTTPS depuis `alb_ingress_cidrs` ; sortie uniquement vers `app-sg`.
- `app-sg` : entrée uniquement depuis `alb-sg` ; sortie HTTP/HTTPS (paquets, SSM via NAT) et vers `db-sg`.
- `db-sg` : entrée uniquement depuis `app-sg` ; aucune sortie.
- Le groupe par défaut du VPC est vidé (module `network`).
- **Aucun SSH** : l'administration passe par AWS Systems Manager Session Manager.

## IAM

- `create_iam_role = true` (compte AWS standard) : rôle EC2 dédié avec `AmazonSSMManagedInstanceCore` et `s3:GetObject` limité à `app/*` du bucket applicatif.
- `create_iam_role = false` (AWS Academy Learner Lab, qui interdit `iam:CreateRole`) : le profil existant `existing_instance_profile_name` (`LabInstanceProfile`) est utilisé. Cet écart est documenté dans `docs/securite.md`.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `vpc_id` | string | — | VPC cible |
| `alb_ingress_cidrs` | list(string) | `["0.0.0.0/0"]` | Sources autorisées vers l'ALB |
| `app_port` | number | `80` | Port applicatif |
| `db_port` | number | `5432` | Port base (5432 ou 3306) |
| `create_iam_role` | bool | `true` | Créer le rôle EC2 |
| `existing_instance_profile_name` | string | `null` | Profil existant si pas de création |
| `app_bucket_arn` | string | `null` | Bucket lisible par les instances |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`alb_security_group_id`, `app_security_group_id`, `db_security_group_id`, `instance_profile_name`, `iam_role_created`.

## Exemple

```hcl
module "security" {
  source                         = "../../modules/security"
  name_prefix                    = "cloud5-dev"
  vpc_id                         = module.network.vpc_id
  create_iam_role                = false
  existing_instance_profile_name = "LabInstanceProfile"
}
```
