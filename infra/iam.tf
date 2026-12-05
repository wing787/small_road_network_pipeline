# 信頼ポリシー: 誰がこのロールを引き受けられるか。
# ECS のタスクだけに限定する（人や他のサービスは引き受けられない）。
data "aws_iam_policy_document" "ecs_tasks_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service" # AWS のサービス。アカウントや IAM ユーザーなら "AWS"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# タスクロール: コンテナ内のコードが S3 を読み書きするときの権限。
# イメージ取得やログ書き込みに使う「実行ロール」とは別に作る。
resource "aws_iam_role" "task_role" {
  name               = "small-road-network-pipeline-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

data "aws_iam_policy_document" "pipeline_bucket_rw" {
  # バケットそのものへの操作
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.terraform_lab.arn]
  }

  # バケットの中身（オブジェクト）への操作
  statement {
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["${aws_s3_bucket.terraform_lab.arn}/*"]
  }
}

resource "aws_iam_policy" "pipeline_bucket_rw" {
  name   = "small-road-network-pipeline-bucket-rw"
  policy = data.aws_iam_policy_document.pipeline_bucket_rw.json
}

resource "aws_iam_role_policy_attachment" "task_role_bucket_rw" {
  role       = aws_iam_role.task_role.name
  policy_arn = aws_iam_policy.pipeline_bucket_rw.arn
}