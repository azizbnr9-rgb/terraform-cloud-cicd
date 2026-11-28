# ---------------------------------------------------------------------------
# Security Groups : chaîne Internet -> ALB -> App -> DB
# Les règles sont déclarées en ressources séparées (aws_vpc_security_group_*_rule)
# pour éviter les cycles et rendre chaque flux lisible dans le plan.
# ---------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-alb-sg"
  description = "ALB : HTTP/HTTPS depuis Internet"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-alb-sg" })
}

resource "aws_security_group" "app" {
  name        = "${var.name_prefix}-app-sg"
  description = "Instances : trafic Web depuis le SG de l ALB uniquement"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-app-sg" })
}

resource "aws_security_group" "db" {
  name        = "${var.name_prefix}-db-sg"
  description = "RDS : connexions depuis le SG applicatif uniquement"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-db-sg" })
}

# --- ALB --------------------------------------------------------------------
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = toset(var.alb_ingress_cidrs)

  security_group_id = aws_security_group.alb.id
  description       = "HTTP depuis ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = toset(var.alb_ingress_cidrs)

  security_group_id = aws_security_group.alb.id
  description       = "HTTPS depuis ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Vers les instances applicatives"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.app.id
}

# --- App --------------------------------------------------------------------
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "Web depuis le SG de l ALB"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.alb.id
}

# Sortie HTTPS/HTTP pour les mises à jour de paquets (via NAT) et les API AWS (SSM).
resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "HTTPS sortant (paquets, API AWS, SSM)"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  description       = "HTTP sortant (depots de paquets)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "Vers la base de donnees"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.db.id
}

# --- DB ---------------------------------------------------------------------
resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "Base de donnees depuis le SG applicatif"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}
# Aucune règle de sortie pour la base : RDS n'initie pas de connexions.

# ---------------------------------------------------------------------------
# IAM : rôle EC2 au moindre privilège (désactivable pour le Learner Lab)
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  count = var.create_iam_role ? 1 : 0

  name               = "${var.name_prefix}-app-role"
  description        = "Role des instances applicatives : SSM et lecture du bucket applicatif"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
  tags               = var.tags
}

# Administration via Session Manager : pas de port SSH ouvert, pas de clé SSH.
resource "aws_iam_role_policy_attachment" "ssm" {
  count = var.create_iam_role ? 1 : 0

  role       = aws_iam_role.app[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "app_s3_read" {
  count = var.create_iam_role && var.app_bucket_arn != null ? 1 : 0

  statement {
    sid       = "ListAppBucket"
    actions   = ["s3:ListBucket"]
    resources = [var.app_bucket_arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["app/*"]
    }
  }

  statement {
    sid       = "ReadAppObjects"
    actions   = ["s3:GetObject"]
    resources = ["${var.app_bucket_arn}/app/*"]
  }
}

resource "aws_iam_role_policy" "app_s3_read" {
  count = var.create_iam_role && var.app_bucket_arn != null ? 1 : 0

  name   = "${var.name_prefix}-app-s3-read"
  role   = aws_iam_role.app[0].id
  policy = data.aws_iam_policy_document.app_s3_read[0].json
}

resource "aws_iam_instance_profile" "app" {
  count = var.create_iam_role ? 1 : 0

  name = "${var.name_prefix}-app-profile"
  role = aws_iam_role.app[0].name
  tags = var.tags
}

check "instance_profile_source" {
  assert {
    condition     = var.create_iam_role || var.existing_instance_profile_name != null
    error_message = "Si create_iam_role = false, existing_instance_profile_name doit être renseigné."
  }
}
