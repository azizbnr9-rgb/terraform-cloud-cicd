# Estimation des coûts

Tarifs à la demande, région **us-east-1**, hors offre gratuite, hors transfert de données. Valeurs indicatives à revalider avec l'[AWS Pricing Calculator](https://calculator.aws/) avant toute mise en production. Mois = 730 h.

## Ressources génératrices de coûts

| Ressource | Tarif unitaire | dev / test | prod |
|---|---|---|---|
| NAT Gateway | 0,045 $/h + 0,045 $/Go traité | 1 | 2 (une par zone) |
| IPv4 publique (EIP NAT, IP de l'ALB) | 0,005 $/h par adresse | 3 | 4 |
| Application Load Balancer | 0,0225 $/h + LCU (~0,008 $/LCU-h) | 1 | 1 |
| EC2 t3.micro / t3.small | 0,0104 / 0,0208 $/h | 2 × t3.micro | 2 × t3.small |
| EBS gp3 | 0,08 $/Go-mois | 2 × 8 Go | 2 × 8 Go |
| RDS PostgreSQL db.t3.micro / db.t3.small | ≈ 0,018 / 0,036 $/h (×2 en Multi-AZ) | 1 × micro | small Multi-AZ |
| Stockage RDS gp3 | ≈ 0,115 $/Go-mois (×2 en Multi-AZ) | 20 Go | 20 Go |
| Secrets Manager | 0,40 $/secret-mois | 1 | 1 |
| S3 (état + bucket applicatif) | 0,023 $/Go-mois + requêtes | < 0,10 $/mois | < 0,50 $/mois |

Gratuits : VPC, sous-réseaux, tables de routage, Internet Gateway, Security Groups, Launch Template, Auto Scaling Group, profils IAM.

## Synthèse

| Poste | dev / test ($/h) | prod ($/h) |
|---|---|---|
| NAT + IPv4 NAT | 0,050 | 0,100 |
| ALB + LCU + IPv4 ALB | 0,041 | 0,041 |
| EC2 + EBS | 0,023 | 0,043 |
| RDS + stockage | 0,021 | 0,078 |
| Secrets Manager, S3 | 0,001 | 0,001 |
| **Total horaire** | **≈ 0,135 $** | **≈ 0,26 $** |
| Journée (24 h) | ≈ 3,25 $ | ≈ 6,30 $ |
| Mois (730 h) | ≈ 99 $ | ≈ 192 $ |

**La NAT Gateway est le premier poste en dev** (≈ 37 %) : c'est le prix de la sortie contrôlée des instances privées.

## Coût de la démonstration

Un cycle complet (apply ≈ 15 min, tests ≈ 15 min, captures ≈ 30 min, destroy ≈ 10 min) dure environ 1 h 15 : **≈ 0,20 $** pour dev. Le budget du Learner Lab (crédit de 50 à 100 $) couvre largement plusieurs répétitions, à condition de détruire l'environnement après chaque séance.

## Mesures de maîtrise

- Une seule NAT en dev/test (`single_nat_gateway = true`), une par zone seulement en prod.
- Types d'instance et classes RDS bornés par validation (t2/t3/t3a nano→medium, db.t3/t4g micro→medium).
- Monitoring détaillé EC2 désactivé, Multi-AZ RDS réservé à la prod, rétention des sauvegardes courte en dev.
- Cycle de vie S3 : expiration des journaux et des anciennes versions.
- `force_destroy` sur le bucket applicatif en dev/test : `terraform destroy` supprime tout.
- **Destruction de l'environnement de test dès la fin de la démonstration** (workflow *Terraform CI/CD*, action `destroy`).
- Tags `Project` / `Environment` / `Owner` pour filtrer les coûts dans AWS Cost Explorer.

Optimisations possibles hors périmètre : VPC endpoints SSM/S3 à la place de la NAT pour la seule administration, instances Graviton (t4g), Savings Plans pour la prod.
