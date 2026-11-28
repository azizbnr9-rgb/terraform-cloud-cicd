# ---------------------------------------------------------------------------
# Bootstrap : bucket S3 hébergeant l'état Terraform des environnements.
# Exécuté une seule fois avant le projet principal (scripts/bootstrap.sh) ;
# son propre état est ensuite migré dans le bucket (clé bootstrap/terraform.tfstate).
# ---------------------------------------------------------------------------
terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "shared"
      Owner       = var.owner
      ManagedBy   = "Terraform"
    }
  }
}

variable "aws_region" {
  description = "Région du bucket d'état."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe de nommage du projet."
  type        = string
  default     = "cloud5"
}

variable "owner" {
  description = "Responsable (tag Owner)."
  type        = string
  default     = "mohamed-aziz-bannour"
}

variable "allowed_principal_arns" {
  description = <<-EOT
    ARN autorisés à accéder à l'état (rôle du pipeline, administrateurs).
    Liste vide : seules les identités IAM du compte y ont accès (cas du Learner Lab,
    où pipeline et administrateur partagent le même rôle voclabs).
  EOT
  type        = list(string)
  default     = []
}

variable "create_bucket_with_cli" {
  description = "Crée le bucket d'état via l'AWS CLI (contournement de la SCP AWS Academy Learner Lab)."
  type        = bool
  default     = true
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  bucket_name = "${var.project_name}-tfstate-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
  bucket_id   = var.create_bucket_with_cli ? terraform_data.state_cli[0].output.bucket : aws_s3_bucket.state[0].id
  bucket_arn  = "arn:${data.aws_partition.current.partition}:s3:::${local.bucket_id}"
}

resource "aws_s3_bucket" "state" {
  count = var.create_bucket_with_cli ? 0 : 1

  bucket = local.bucket_name

  lifecycle {
    prevent_destroy = true # l'historique de l'état ne doit pas être supprimé par erreur
  }
}

# Learner Lab : une SCP interdit s3:GetBucketObjectLockConfiguration (lu par aws_s3_bucket).
# Le bucket est créé par l'AWS CLI ; ses propriétés restent gérées par Terraform.
resource "terraform_data" "state_cli" {
  count = var.create_bucket_with_cli ? 1 : 0

  input = {
    bucket = local.bucket_name
    region = var.aws_region
  }

  provisioner "local-exec" {
    command = "aws s3api head-bucket --bucket ${self.input.bucket} 2>/dev/null || aws s3api create-bucket --bucket ${self.input.bucket} --region ${self.input.region} ${self.input.region == "us-east-1" ? "" : "--create-bucket-configuration LocationConstraint=${self.input.region}"}"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = local.bucket_id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = local.bucket_id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = local.bucket_id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = local.bucket_id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = local.bucket_id

  rule {
    id     = "noncurrent-state-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }

  depends_on = [aws_s3_bucket_versioning.state]
}

data "aws_iam_policy_document" "state" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [
      local.bucket_arn,
      "${local.bucket_arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  statement {
    sid       = "DenyUnencryptedObjectUploads"
    effect    = "Deny"
    actions   = ["s3:PutObject"]
    resources = [
      "${local.bucket_arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "StringNotEquals"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["AES256"]
    }

    condition {
      test     = "Null"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["false"]
    }
  }

  dynamic "statement" {
    for_each = length(var.allowed_principal_arns) > 0 ? [1] : []

    content {
      sid       = "RestrictToPipelineAndAdmins"
      effect    = "Deny"
      actions   = ["s3:*"]
      resources = [
        local.bucket_arn,
        "${local.bucket_arn}/*",
      ]

      principals {
        type        = "*"
        identifiers = ["*"]
      }

      condition {
        test     = "ArnNotLike"
        variable = "aws:PrincipalArn"
        values   = concat(var.allowed_principal_arns, [
          "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root",
        ])
      }
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket = local.bucket_id
  policy = data.aws_iam_policy_document.state.json

  depends_on = [aws_s3_bucket_public_access_block.state]
}

output "state_bucket" {
  description = "Bucket à passer à terraform init -backend-config=\"bucket=...\"."
  value       = local.bucket_id
}

output "state_keys" {
  description = "Clés d'état séparées par environnement."
  value       = { for e in ["dev", "test", "prod"] : e => "${e}/terraform.tfstate" }
}
