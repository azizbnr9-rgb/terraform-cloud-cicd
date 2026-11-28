# Backend distant S3. Le nom du bucket (qui contient l'ID du compte) est fourni à
# l'initialisation : terraform init -backend-config="bucket=<bucket-etat>"
# (fait automatiquement par scripts/tf.sh et par le pipeline).
terraform {
  backend "s3" {
    key          = "test/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
