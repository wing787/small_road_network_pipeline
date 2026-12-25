# イメージのタグ（git の短縮コミット ID）。コミットごとに変わるので、コードに書かず
# plan / apply のときに -var image_tag=... で渡す。
variable "image_tag" {
  type        = string
  description = "ECR に push したイメージのタグ（git rev-parse --short HEAD）"
}

# タスクを入れる箱。Fargate なのでサーバーは持たない。
resource "aws_ecs_cluster" "pipeline" {
  name = "small-road-network-pipeline"
}

# どのイメージを、どの権限・サイズ・ネットワークで動かすかの設計図。
resource "aws_ecs_task_definition" "pipeline" {
  family                   = "small-road-network-pipeline"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 1024                            # 1 vCPU
  memory                   = 2048                            # 仮の値。S3 の単位でピークメモリを測って決め直す
  execution_role_arn       = aws_iam_role.execution_role.arn # ECS がイメージ取得とログ書き込みに使う
  task_role_arn            = aws_iam_role.task_role.arn      # コンテナの中のコードが S3 に使う

  # Mac（Apple Silicon）で作った arm64 イメージに合わせる。未指定だと x86_64 として扱われる想定
  runtime_platform {
    cpu_architecture        = "ARM64"
    operating_system_family = "LINUX"
  }

  # コマンドは書かない。イメージの ENTRYPOINT / CMD を使い、必要なら run-task の overrides で上書きする
  container_definitions = jsonencode([
    {
      name      = "pipeline"
      image     = "${aws_ecr_repository.pipeline.repository_url}:${var.image_tag}"
      essential = true

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.pipeline.name # awslogs は ARN ではなく名前を受け取る
          "awslogs-region"        = "ap-northeast-1"
          "awslogs-stream-prefix" = "pipeline"
        }
      }
    }
  ])
}
