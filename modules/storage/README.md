# Module `storage`

Bucket S3 pour les ressources applicatives, les journaux (dont les journaux d'accès de l'ALB) et les sauvegardes.

- Nom unique : `<projet>-<env>-assets-<account_id>`.
- Accès public entièrement bloqué, ACL désactivées (`BucketOwnerEnforced`).
- Versioning activé, chiffrement SSE-S3 (AES256).
- Politique : refus de tout accès non TLS ; écriture autorisée pour Elastic Load Balancing uniquement sous `logs/alb/`.
- Cycle de vie : expiration de `logs/` après `log_retention_days`, des anciennes versions après `noncurrent_version_retention_days`, des envois multipart incomplets après 7 jours.

Sur AWS Academy Learner Lab, `create_bucket_with_cli = true` : une SCP interdit `s3:GetBucketObjectLockConfiguration`, que la ressource `aws_s3_bucket` lit après la création. Le bucket est alors créé (et vidé puis supprimé au destroy, `scripts/delete-bucket.sh`) par l'AWS CLI ; versioning, chiffrement, accès public, politique et cycle de vie restent gérés par Terraform.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `force_destroy` | bool | `false` | Vider le bucket lors d'un destroy |
| `log_retention_days` | number | `30` | Rétention des journaux |
| `noncurrent_version_retention_days` | number | `30` | Rétention des anciennes versions |
| `enable_alb_log_delivery` | bool | `true` | Politique de livraison des journaux ALB |
| `create_bucket_with_cli` | bool | `false` | Création par l'AWS CLI (Learner Lab) |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`bucket_id`, `bucket_arn`, `alb_logs_prefix`.

## Exemple

```hcl
module "storage" {
  source        = "../../modules/storage"
  name_prefix   = "cloud5-dev"
  force_destroy = true
}
```
