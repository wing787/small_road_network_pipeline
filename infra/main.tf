provider "aws" {
  region              = "ap-northeast-1"
  allowed_account_ids = ["754640391511"] # 文字列のリスト

  # このプロバイダで作るものすべてに、自動でタグを付ける
  default_tags {
    tags = {
      Project   = "small-road-network-pipeline"
      ManagedBy = "terraform"
    }
  }
}

resource "aws_s3_bucket" "terraform_lab" {
  bucket = "small-road-network-pipeline-bytf-k8m2"
}

resource "aws_s3_bucket_public_access_block" "terraform_lab" {
  bucket                  = aws_s3_bucket.terraform_lab.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_lab" {
  bucket = aws_s3_bucket.terraform_lab.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256" # `aws s3api get-bucket-encryption --bucket <バケット名>`でわかる値
    }
  }
}

resource "aws_s3_bucket_versioning" "terraform_lab" {
  bucket = aws_s3_bucket.terraform_lab.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_ownership_controls" "terraform_lab" {
  bucket = aws_s3_bucket.terraform_lab.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}