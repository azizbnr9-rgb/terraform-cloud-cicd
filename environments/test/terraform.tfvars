# Environnement test : proche de la prod mais réduit, apply après revue (approbation manuelle).
environment = "test"
owner       = "mohamed-aziz-bannour"
aws_region  = "us-east-1"

vpc_cidr            = "10.30.0.0/16"
public_subnet_cidrs = ["10.30.1.0/24", "10.30.2.0/24"]
app_subnet_cidrs    = ["10.30.11.0/24", "10.30.12.0/24"]
db_subnet_cidrs     = ["10.30.21.0/24", "10.30.22.0/24"]
single_nat_gateway  = true

instance_type = "t3.micro"
min_size      = 2
max_size      = 3

db_instance_class          = "db.t3.micro"
db_multi_az                = false
db_backup_retention_period = 3
db_deletion_protection     = false

force_destroy_bucket    = true
alb_deletion_protection = false

create_iam_role                = false
existing_instance_profile_name = "LabInstanceProfile"
create_buckets_with_cli        = true # SCP Learner Lab sur s3:GetBucketObjectLockConfiguration
