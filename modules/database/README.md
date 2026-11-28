# Module `database`

Instance RDS PostgreSQL privée, son subnet group et son parameter group.

- Sous-réseaux DB isolés (aucune route Internet), `publicly_accessible = false`, accès réservé au SG applicatif.
- Mot de passe administrateur généré et géré par **AWS Secrets Manager** (`manage_master_user_password`) : aucun secret dans Git, les variables ou l'état.
- Stockage gp3 chiffré, SSL imposé (`rds.force_ssl = 1`), journalisation des connexions.
- Multi-AZ, rétention des sauvegardes, protection contre la suppression et instantané final pilotés par variables (dev/test économiques, prod protégée).

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `db_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux DB |
| `security_group_id` | string | — | SG de la base |
| `engine_version` | string | `16` | 15, 16 ou 17 |
| `db_instance_class` | string | `db.t3.micro` | t3/t4g micro→medium |
| `allocated_storage` | number | `20` | 20 à 100 Gio |
| `db_name` | string | `appdb` | Base initiale |
| `master_username` | string | `dbadmin` | Administrateur |
| `multi_az` | bool | `false` | Haute disponibilité |
| `backup_retention_period` | number | `1` | 0 à 35 jours |
| `deletion_protection` | bool | `false` | Protection suppression |
| `skip_final_snapshot` | bool | `true` | Pas d'instantané final |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`db_identifier`, `db_endpoint`, `db_address`, `db_port`, `db_name`, `master_user_secret_arn`, `publicly_accessible`.

## Exemple

```hcl
module "database" {
  source            = "../../modules/database"
  name_prefix       = "cloud5-dev"
  db_subnet_ids     = module.network.db_subnet_ids
  security_group_id = module.security.db_security_group_id
  db_instance_class = "db.t3.micro"
}
```

Récupérer le mot de passe (administrateur autorisé uniquement) :

```bash
aws secretsmanager get-secret-value --secret-id "$(terraform output -raw db_secret_arn)" --query SecretString --output text
```
