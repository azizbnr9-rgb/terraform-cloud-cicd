# Module `compute`

Launch Template, Auto Scaling Group et politique de scaling des instances applicatives.

- AMI : dernière Amazon Linux 2023 x86_64 publiée par Amazon.
- `user_data` (`templates/user_data.sh.tftpl`) : installe nginx, publie une page affichant le nom d'hôte, l'ID d'instance, la zone et l'IP privée, et un endpoint `/health`.
- IMDSv2 obligatoire, volume racine gp3 chiffré, aucune key pair (administration par SSM).
- ASG réparti sur les sous-réseaux applicatifs privés, health check de type ELB, instance refresh progressif à chaque nouvelle version du Launch Template.
- Politique Target Tracking sur le CPU moyen (`cpu_target_value`).
- `desired_capacity` est ignoré après création pour permettre le test d'Auto Scaling manuel.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `project_name` | string | — | Affiché sur la page |
| `environment` | string | — | Affiché sur la page |
| `app_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux privés |
| `security_group_id` | string | — | SG applicatif |
| `instance_profile_name` | string | — | Profil IAM |
| `target_group_arns` | list(string) | — | Target Groups |
| `instance_type` | string | `t3.micro` | t2/t3/t3a nano→medium |
| `min_size` | number | `2` | ≥ 2 |
| `max_size` | number | `4` | 2 à 10 |
| `desired_capacity` | number | `null` | Défaut = `min_size` |
| `cpu_target_value` | number | `50` | Cible CPU (%) |
| `root_volume_size` | number | `8` | Gio |
| `tags` | map(string) | `{}` | Tags des instances/volumes |

## Sorties

`autoscaling_group_name`, `launch_template_id`, `launch_template_version`, `ami_id`.

## Exemple

```hcl
module "compute" {
  source                = "../../modules/compute"
  name_prefix           = "cloud5-dev"
  project_name          = "cloud5"
  environment           = "dev"
  app_subnet_ids        = module.network.app_subnet_ids
  security_group_id     = module.security.app_security_group_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
  instance_type         = "t3.micro"
  min_size              = 2
  max_size              = 4
}
```
