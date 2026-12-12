# Fargate のコンテナの標準出力・エラーの送り先
resource "aws_cloudwatch_log_group" "pipeline" {
  name              = "/ecs/small-road-network-pipeline"
  retention_in_days = 14 # 学習用とするために短めにしたいが、進捗状況に合わせるためバッファを設ける
}