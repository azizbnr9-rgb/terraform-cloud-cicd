# Résultats des tests obligatoires

Résultats produits par le workflow *Tests fonctionnels* (`scripts/run-tests.sh`) et par le pipeline *Terraform CI/CD*. Les captures correspondantes sont dans [captures/](captures/).

| Test | Procédure | Résultat attendu | Résultat obtenu |
|---|---|---|---|
| Format | `terraform fmt -check -recursive` | Aucune différence | _à compléter après exécution_ |
| Validation | `terraform validate` | Success | _à compléter_ |
| Plan | `terraform plan` | Plan sans erreur | _à compléter_ |
| Accès Web | Ouvrir l'URL de l'ALB | Page disponible | _à compléter_ |
| Répartition | Actualiser plusieurs fois | Plusieurs hôtes observés | _à compléter_ |
| Panne | Arrêter une instance | Service toujours disponible | _à compléter_ |
| Auto Scaling | Modifier temporairement la capacité | Nombre d'instances adapté | _à compléter_ |
| Sécurité DB | Tester depuis Internet | Accès refusé | _à compléter_ |
| Destruction | `terraform destroy` | Ressources supprimées | _à compléter_ |
