# 既定 VPC とそのサブネットを使う（読み取るだけなので destroy しても消えない）。
# どのサブネットもインターネットへの経路があるため、タスクにパブリック IP を付ければ
# NAT Gateway（時間課金）なしで ECR や S3 に届く。
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# バッチは外からの接続を受けないため、内向きのルールは作らない。
resource "aws_security_group" "pipeline" {
  name        = "small-road-network-pipeline"
  description = "Batch task: outbound HTTPS only"
  vpc_id      = data.aws_vpc.default.id
}

# ECR・CloudWatch Logs・S3 との通信はすべて HTTPS なので、外向きは 443 だけ許可する。
# AWS が自動で付ける「外向きは全部許可」は Terraform が消すため、このルールが無いと
# イメージを取得できない。
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.pipeline.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

# aws ecs run-task のネットワーク設定に渡す値
output "subnet_ids" {
  value = data.aws_subnets.default.ids
}

output "security_group_id" {
  value = aws_security_group.pipeline.id
}
