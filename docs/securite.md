# Choix de sécurité

## 1. Segmentation réseau

| Niveau | Route par défaut | Exposition |
|---|---|---|
| Public (ALB, NAT) | Internet Gateway | Seul l'ALB reçoit du trafic entrant |
| App (privé) | NAT Gateway | Aucune IP publique, aucun trafic entrant direct |
| DB (privé isolé) | **aucune** | Ni entrée ni sortie Internet |

`map_public_ip_on_launch = false` partout ; le groupe de sécurité par défaut du VPC est vidé.

## 2. Security Groups (moindre privilège réseau)

| SG | Entrant | Sortant |
|---|---|---|
| `alb-sg` | 80, 443 depuis `alb_ingress_cidrs` (Internet) | `app_port` vers `app-sg` uniquement |
| `app-sg` | `app_port` depuis `alb-sg` uniquement | 80/443 (paquets, API AWS via NAT), 5432 vers `db-sg` |
| `db-sg` | 5432 depuis `app-sg` uniquement | aucun |

Les règles référencent des **groupes** et non des plages IP : une instance hors de l'ASG ne peut pas joindre la base, même dans le VPC.

## 3. Accès administratif limité et justifié

- Aucun port SSH ouvert, aucune key pair associée.
- Administration exceptionnelle via **AWS Systems Manager Session Manager** (sessions authentifiées par IAM, journalisées), justifiée pour le diagnostic du `user_data`.
- La base n'est administrable que depuis une instance applicative (via Session Manager), avec le secret Secrets Manager.

## 4. Gestion des secrets

| Secret | Traitement |
|---|---|
| Mot de passe RDS | Généré par RDS, stocké dans Secrets Manager (`manage_master_user_password`). Absent de Git, des variables et de l'état |
| Identifiants AWS du pipeline | OIDC (aucun secret) sur compte standard ; secrets chiffrés GitHub en Learner Lab, masqués dans les journaux |
| Identifiants AWS locaux | Variables d'environnement de session / profil AWS CLI, jamais dans le dépôt |

Contrôles : `.gitignore` (état, plans, `.terraform`, `*.secret.tfvars`, `.env`, clés), `scripts/check-secrets.sh` exécuté par le pipeline (motifs `AKIA/ASIA`, mots de passe, clés privées, fichiers d'état versionnés).

## 5. Chiffrement

| Donnée | Chiffrement |
|---|---|
| État Terraform | SSE-S3 sur le bucket + `encrypt = true` côté backend ; dépôt non chiffré refusé par la politique du bucket ; TLS obligatoire |
| Bucket applicatif | SSE-S3 (compatible livraison des journaux ALB), TLS obligatoire |
| Volumes EBS | gp3 chiffrés |
| RDS | `storage_encrypted = true`, connexions SSL imposées (`rds.force_ssl = 1`) |
| Transit public | HTTPS TLS 1.2/1.3 dès qu'un certificat ACM est fourni (redirection HTTP→HTTPS) |

## 6. Buckets S3

Accès public bloqué (4 options), ACL désactivées (`BucketOwnerEnforced`), versioning, cycle de vie (journaux 30 j, anciennes versions 30 j / 90 j pour l'état), politique refusant tout accès non TLS. Seul Elastic Load Balancing peut écrire, et uniquement sous `logs/alb/`.

## 7. IAM

**Conception (compte standard, `create_iam_role = true`)** : rôle EC2 dédié avec seulement `AmazonSSMManagedInstanceCore` et `s3:GetObject`/`s3:ListBucket` limités au préfixe `app/` du bucket applicatif.

**Écart documenté (Learner Lab)** : le Learner Lab refuse `iam:CreateRole` ; le profil fourni `LabInstanceProfile` est utilisé (`create_iam_role = false`). Ce profil est plus large que nécessaire : c'est une contrainte de l'environnement pédagogique, pas un choix de conception. Le code du rôle restreint est présent, testé par `validate`, et s'active par une seule variable.

**Pipeline** : rôle OIDC limité au dépôt et à la branche (`sub = repo:<owner>/<repo>:ref:refs/heads/main` pour l'apply) sur compte standard ; accès au bucket d'état restreignable via `allowed_principal_arns` du bootstrap.

## 8. Instances

IMDSv2 obligatoire (`http_tokens = required`, hop limit 1) contre le vol de jetons par SSRF ; AMI Amazon Linux 2023 à jour ; `dnf update` au démarrage ; remplacement automatique des instances non saines (health check ELB).

## 9. Contrôle des déploiements

- Plan systématique et lisible avant tout apply (commentaire de PR, résumé, artefact).
- Le job d'apply applique le **plan enregistré** relu, pas un nouveau calcul.
- `test` et `prod` exigent une approbation manuelle (GitHub Environments) ; `prod` refusé hors de `main`.
- Verrou d'état S3 natif (`use_lockfile`) + `concurrency` GitHub : pas de modification concurrente.
- Protection contre la suppression de l'ALB et de RDS en prod ; instantané final RDS en prod.
