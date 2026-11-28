# Résultats des tests obligatoires

Tests exécutés le 28/11/2026 sur l'environnement **dev** (us-east-1), par le pipeline *Terraform CI/CD* (runs n°5 et n°6) et par le workflow *Tests fonctionnels* (`scripts/run-tests.sh`, run n°1). Les captures sont dans [captures/](captures/).

| Test | Procédure | Résultat attendu | Résultat obtenu | Capture |
|---|---|---|---|---|
| Format | `terraform fmt -check -recursive` | Aucune différence | Réussi (run n°5) | [01b](captures/01b-pipeline-qualite-fmt-validate.jpg) |
| Validation | `terraform validate` (bootstrap, modules, environnements) | Success | Réussi (run n°5) | [01b](captures/01b-pipeline-qualite-fmt-validate.jpg) |
| Plan | `terraform plan` sur le backend S3 | Plan sans erreur | Réussi (run n°5) | [01c](captures/01c-pipeline-plan.jpg) |
| Apply | Apply du plan enregistré | Infrastructure créée | Réussi (run n°5, 3 min 56 s) | [01](captures/01-pipeline-reussi.jpg) |
| Health checks | État du Target Group | Cibles saines | Réussi : 2 cibles Healthy | [03](captures/03-target-group-sain.jpg) |
| Accès Web | Ouvrir l'URL de l'ALB | Page disponible | Réussi : HTTP 200 | [07a](captures/07a-page-web-instance-b.jpg) |
| Répartition | 30 requêtes sur l'ALB | Plusieurs hôtes observés | Réussi : 14 sur ip-10-20-11-163, 16 sur ip-10-20-12-136 | [07b](captures/07b-page-web-instance-a.jpg) |
| Deux zones | Zones des instances | 2 AZ | Réussi : us-east-1a et us-east-1b | [04b](captures/04b-asg-instances.jpg) |
| Panne | Arrêter une instance, 60 requêtes | Service toujours disponible | Partiel : 54/60 réponses HTTP 200 (90 %), 6 erreurs pendant la détection par l'ALB | [08a](captures/08a-panne-instance-arretee.jpg), [08b](captures/08b-panne-site-toujours-disponible.jpg) |
| Auto-réparation | Observer l'ASG après la panne | Instance remplacée | Réussi : 2 cibles Healthy | [04a](captures/04a-asg-capacite.jpg) |
| Auto Scaling | Capacité désirée 2 → 3 | Nombre d'instances adapté | Réussi : 3 Healthy, puis retour à 2 | — |
| Sécurité DB | Connexion au port 5432 depuis Internet | Accès refusé | Réussi : PubliclyAccessible=False, IP privée 10.20.21.149, port injoignable | [05a](captures/05a-rds-acces-internet-desactive.jpg), [05b](captures/05b-rds-sg-depuis-app-uniquement.jpg), [05c](captures/05c-rds-subnet-group-prive.jpg) |
| Backend distant | État dans S3, versionné | État hors du poste | Réussi : dev/terraform.tfstate versionné | [06a](captures/06a-backend-s3-dossiers.jpg), [06b](captures/06b-backend-etat-dev-versions.jpg) |
| VPC | Sous-réseaux créés | 6 sous-réseaux sur 2 AZ | Réussi | [02](captures/02-vpc-sous-reseaux.jpg) |
| Destruction | `terraform destroy` via le pipeline | Ressources supprimées | Réussi (run n°6, 3 min 37 s) | [09](captures/09-destroy-dev-reussi.jpg) |

**Bilan :** tous les tests sont réussis sauf le test de panne, partiellement réussi. Le site est resté disponible, mais 6 requêtes sur 60 ont échoué pendant les ~30 s où l'ALB détectait l'instance arrêtée (2 health checks à 15 s) puis la retirait (désenregistrement de 30 s). Amélioration : health check toutes les 5 s et délai de désenregistrement réduit.
