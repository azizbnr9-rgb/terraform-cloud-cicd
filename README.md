# Terraform Cloud Project — Infrastructure AWS avec CI/CD

Plateforme Web hautement disponible sur AWS, décrite en Terraform modulaire, déployable en **dev / test / prod**, avec état distant chiffré et pipeline **GitHub Actions** qui vérifie, planifie et contrôle chaque déploiement.

> Projet Terraform 5 — Parcours Cloud et Réseaux · Auteur : Mohamed Aziz Bannour

![Architecture](docs/architecture.svg)

## Sommaire

1. [Architecture](#1-architecture)
2. [Prérequis](#2-prérequis)
3. [Authentification sans secret en clair](#3-authentification-sans-secret-en-clair)
4. [Déploiement pas à pas](#4-déploiement-pas-à-pas)
5. [Modules](#5-modules)
6. [Variables et sorties principales](#6-variables-et-sorties-principales)
7. [Pipeline CI/CD](#7-pipeline-cicd)
8. [Tests](#8-tests)
9. [Coûts et limites connues](#9-coûts-et-limites-connues)
10. [Dépannage](#10-dépannage)

---

## 1. Architecture

| Couche | Ressources | Emplacement |
|---|---|---|
| Accès | Application Load Balancer (HTTP, HTTPS si certificat ACM) | 2 sous-réseaux publics |
| Application | Launch Template + Auto Scaling Group (≥ 2 instances Amazon Linux 2023 + nginx) | 2 sous-réseaux privés |
| Données | RDS PostgreSQL 16 (Multi-AZ en prod), mot de passe dans Secrets Manager | 2 sous-réseaux privés isolés |
| Sortie | NAT Gateway (1 en dev/test, 1 par zone en prod) | sous-réseaux publics |
| Stockage | S3 (ressources, journaux ALB, sauvegardes) chiffré, versionné, privé | régional |
| État | Bucket S3 chiffré, versionné, verrou natif `use_lockfile` | régional |

Plan d'adressage (dev — test utilise `10.30.x`, prod `10.40.x`) :

| Composant | CIDR |
|---|---|
| VPC | 10.20.0.0/16 |
| Public A / B | 10.20.1.0/24 · 10.20.2.0/24 |
| App A / B | 10.20.11.0/24 · 10.20.12.0/24 |
| DB A / B | 10.20.21.0/24 · 10.20.22.0/24 |

Flux autorisés : `Internet → ALB (80/443) → instances (80, depuis le SG de l'ALB uniquement) → RDS (5432, depuis le SG applicatif uniquement)`. Détails : [docs/securite.md](docs/securite.md).

Organisation du dépôt :

```
terraform-cloud-project/
├── .github/workflows/
│   ├── terraform.yml     # fmt, validate, plan, apply contrôlé, destroy
│   ├── bootstrap.yml     # création du backend distant
│   └── tests.yml         # tests fonctionnels obligatoires
├── bootstrap/            # bucket d'état (exécuté une seule fois)
├── modules/
│   ├── network/  security/  load-balancer/
│   └── compute/  database/  storage/
├── environments/
│   ├── dev/  test/  prod/   # mêmes modules, variables et état distincts
├── scripts/              # bootstrap.sh, tf.sh, run-tests.sh, check-secrets.sh
├── docs/                 # architecture, sécurité, coûts, tests, captures
├── .gitignore  README.md  LICENSE
```

## 2. Prérequis

| Outil | Version |
|---|---|
| Terraform | ≥ 1.10 (verrouillage S3 natif) — pipeline en 1.10.5 |
| Fournisseur AWS | `hashicorp/aws ~> 5.0` |
| AWS CLI | v2 |
| Git, bash, curl | — |

Compte cloud : **AWS Academy Learner Lab** (région `us-east-1`) ou compte AWS standard. Le Learner Lab interdit la création de rôles IAM : les instances utilisent le profil existant `LabInstanceProfile` (`create_iam_role = false`). Sur un compte standard, passer `create_iam_role = true` pour créer le rôle au moindre privilège fourni par le module `security`.

## 3. Authentification sans secret en clair

Aucune clé n'est jamais écrite dans le dépôt, les `*.tfvars` ou les journaux.

**En local** — variables d'environnement de la session (Learner Lab → *AWS Details* → *AWS CLI*) ou profil `~/.aws/credentials` :

```bash
export AWS_REGION=us-east-1
aws sts get-caller-identity   # vérifie la session
```

**Dans le pipeline** — deux modes, choisis automatiquement :

1. **Identité fédérée OIDC (recommandé, compte standard)** : définir la variable de dépôt `AWS_ROLE_ARN` (rôle IAM approuvant `token.actions.githubusercontent.com`). Aucun secret stocké.
2. **Secrets chiffrés GitHub (Learner Lab, où OIDC est impossible)** : *Settings → Secrets and variables → Actions* : `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`. Les identifiants du Learner Lab expirent avec la session (≈ 4 h) : les mettre à jour à chaque nouvelle session. GitHub masque ces valeurs dans les journaux.

Le mot de passe RDS est généré par AWS et stocké dans **Secrets Manager** (`manage_master_user_password`) ; il n'existe ni dans Git ni dans l'état.

## 4. Déploiement pas à pas

### 4.1 Backend distant (une seule fois)

```bash
./scripts/bootstrap.sh
# ou : Actions → "Bootstrap backend" → Run workflow
```

Crée `cloud5-tfstate-<account_id>-us-east-1` (chiffré, versionné, accès public bloqué, TLS obligatoire), puis y migre son propre état. Chaque environnement a sa clé : `dev/terraform.tfstate`, `test/…`, `prod/…`.

### 4.2 Init, plan, apply, destroy

```bash
./scripts/tf.sh dev plan          # init du backend + plan enregistré + plan.txt lisible
./scripts/tf.sh dev apply         # applique le plan enregistré
./scripts/tf.sh dev output        # URL de l'ALB, ASG, endpoint RDS…
./scripts/tf.sh dev destroy       # suppression complète
```

Équivalent manuel :

```bash
cd environments/dev
terraform init -backend-config="bucket=cloud5-tfstate-<account_id>-us-east-1"
terraform fmt -check -recursive ../..
terraform validate
terraform plan -out=tfplan && terraform show -no-color tfplan > plan.txt
terraform apply tfplan
terraform destroy
```

L'apply de `prod` est refusé par `tf.sh` hors pipeline (garde-fou `CONFIRM_PROD`).

## 5. Modules

| Module | Responsabilités | Doc |
|---|---|---|
| `network` | VPC, 6 sous-réseaux, IGW, NAT, tables de routage | [README](modules/network/README.md) |
| `security` | Security Groups en chaîne, rôle IAM EC2 au moindre privilège | [README](modules/security/README.md) |
| `load-balancer` | ALB, listeners HTTP/HTTPS, Target Group, health checks | [README](modules/load-balancer/README.md) |
| `compute` | Launch Template (IMDSv2, EBS chiffré, user_data), ASG, scaling CPU | [README](modules/compute/README.md) |
| `database` | RDS PostgreSQL privé, subnet group, parameter group (SSL forcé) | [README](modules/database/README.md) |
| `storage` | S3 versionné, chiffré, privé, cycle de vie, journaux ALB | [README](modules/storage/README.md) |

Chaque module contient `main.tf`, `variables.tf` (typées, décrites, validées), `outputs.tf`, `versions.tf` et `README.md`.

## 6. Variables et sorties principales

| Variable | dev | test | prod | Description |
|---|---|---|---|---|
| `aws_region` | us-east-1 | us-east-1 | us-east-1 | Région |
| `environment` | dev | test | prod | Environnement |
| `vpc_cidr` | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 | Bloc réseau |
| `instance_type` | t3.micro | t3.micro | t3.small | Type d'instance |
| `min_size` / `max_size` | 2 / 4 | 2 / 3 | 2 / 6 | Capacité ASG |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.small | Classe RDS |
| `db_multi_az` | false | false | true | RDS Multi-AZ |
| `single_nat_gateway` | true | true | false | NAT unique ou par zone |
| `db_deletion_protection` | false | false | true | Protection base |
| `project_name` | cloud5 | cloud5 | cloud5 | Préfixe de nommage |

Conventions : noms `<projet>-<env>-<ressource>` (ex. `cloud5-dev-alb`), tags `Project`, `Environment`, `Owner`, `ManagedBy` appliqués par `default_tags`, variables en `snake_case`. Modèles sans secret : `environments/*/terraform.tfvars.example`.

| Sortie | Usage |
|---|---|
| `alb_url` | URL de l'application |
| `autoscaling_group_name` | Tests de panne / scaling |
| `db_endpoint`, `db_publicly_accessible` | Connexion privée, preuve d'isolement |
| `db_secret_arn` | Secret des identifiants RDS |
| `vpc_id`, `*_subnet_ids`, `app_bucket` | Vérifications et captures |

## 7. Pipeline CI/CD

Fichier : [.github/workflows/terraform.yml](.github/workflows/terraform.yml)

| Déclencheur | Étapes | Déploiement |
|---|---|---|
| Pull Request vers `main` | checkout → Terraform → auth AWS → `fmt -check` → `init` → `validate` → contrôle des secrets → `plan` dev/test/prod | Aucun. Plan publié en commentaire de PR, dans le résumé du run et en artefact (`tfplan`, `plan.txt`) |
| Push sur `main` | idem pour dev | **dev** appliqué automatiquement à partir du plan enregistré |
| Manuel (`workflow_dispatch`) | plan / apply / destroy d'un environnement | **test** et **prod** : approbation manuelle via GitHub Environments ; **prod** uniquement depuis `main` |

Configuration GitHub (une fois) :

1. *Settings → Environments* : créer `dev`, `test`, `prod`. Pour `test` et `prod` : *Required reviewers*. Pour `prod` : *Deployment branches* = `main`.
2. *Settings → Branches* : protéger `main` (PR obligatoire, check « Qualité » requis).
3. *Settings → Secrets and variables → Actions* : secrets AWS (cf. §3) ; variables optionnelles `AWS_REGION`, `PROJECT_NAME`, `TF_STATE_BUCKET`, `AWS_ROLE_ARN`.

Le job d'apply ré-applique **exactement** le plan relu (artefact `tfplan`) ; la concurrence par environnement et le verrou S3 empêchent deux exécutions simultanées.

## 8. Tests

Workflow *Tests fonctionnels* ([tests.yml](.github/workflows/tests.yml)) ou en local :

```bash
./scripts/run-tests.sh dev all     # web | distribution | db | failover | scaling
```

| Test | Procédure | Résultat attendu |
|---|---|---|
| Format | `terraform fmt -check -recursive` | Aucune différence |
| Validation | `terraform validate` | Success |
| Plan | `terraform plan` | Plan sans erreur |
| Accès Web | `curl` de l'URL de l'ALB | HTTP 200 |
| Répartition | 30 requêtes | ≥ 2 hôtes distincts, 2 zones |
| Panne | Arrêt d'une instance + 60 requêtes | Service disponible, instance remplacée |
| Auto Scaling | Capacité +1 puis retour | Nouvelle cible Healthy |
| Sécurité DB | Connexion 5432 depuis Internet | Refusée (IP privée, `PubliclyAccessible=false`) |
| Destruction | `terraform destroy` | Ressources supprimées |

Résultats obtenus : [docs/tests.md](docs/tests.md).

## 9. Coûts et limites connues

Détail : [docs/couts.md](docs/couts.md). Ressources payantes principales : NAT Gateway, ALB, RDS, instances EC2, adresses IPv4 publiques. Ordre de grandeur dev : **≈ 0,14 $/h (≈ 3,3 $/jour)**.

**Détruire l'environnement de test dès la fin de la démonstration** (`./scripts/tf.sh test destroy` ou workflow avec `action=destroy`).

Limites :
- Learner Lab : pas de création de rôle IAM ni de fournisseur OIDC → profil `LabInstanceProfile` et secrets GitHub de session ; identifiants à renouveler toutes les ~4 h ; les ressources EC2 sont arrêtées à la fin de la session.
- Learner Lab : une SCP interdit `s3:GetBucketObjectLockConfiguration` (lu par `aws_s3_bucket`) → les buckets sont créés par l'AWS CLI (`create_buckets_with_cli = true`), leurs propriétés restant gérées par Terraform ; descriptions des Security Groups en ASCII (contrainte de l'API EC2).
- HTTPS nécessite un domaine et un certificat ACM (`certificate_arn`) ; sans cela, l'ALB sert HTTP.
- La base n'est pas utilisée par la page de démonstration (elle valide l'architecture 3 tiers et l'isolement).
- Prod a `deletion_protection` sur l'ALB et RDS : désactiver ces variables avant un destroy volontaire.

## 10. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| `ExpiredToken` / `InvalidClientTokenId` | Session Learner Lab expirée | Redémarrer le lab, mettre à jour les 3 secrets GitHub / variables locales |
| `Error acquiring the state lock` | Exécution concurrente ou interrompue | Attendre ; sinon `terraform force-unlock <ID>` après vérification |
| `NoSuchBucket` au `init` | Backend non créé | Lancer `scripts/bootstrap.sh` / workflow Bootstrap |
| Cibles `unhealthy` | user_data en cours ou NAT absente | Attendre 3 min ; vérifier `/var/log/user-data.log` via Session Manager |
| `AccessDenied` sur `iam:CreateRole` | Learner Lab | `create_iam_role = false`, `existing_instance_profile_name = "LabInstanceProfile"` |
| `AccessDenied` sur `GetBucketObjectLockConfiguration` | SCP Learner Lab | `create_buckets_with_cli = true` |
| `fmt -check` échoue | Code non formaté | `terraform fmt -recursive` puis commit |
| Destroy prod bloqué | Protections actives | Passer `db_deletion_protection` et `alb_deletion_protection` à `false`, apply, puis destroy |
| `InvalidParameterCombination` RDS | Version/classe indisponible | Vérifier `aws rds describe-orderable-db-instance-options --engine postgres` |
