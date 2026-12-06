# M1 のコンテナイメージの置き場。Fargate はここからイメージを取得する
resource "aws_ecr_repository" "pipeline" {
  name                 = "small-road-network-pipeline"
  image_tag_mutability = "IMMUTABLE" # 同じタグで上書きさせない（どのイメージが動いたかをタグで特定するため）
  force_delete         = true        # 学習用。destroy のたびにイメージを手で消さずに済むように。本番では false

  image_scanning_configuration {
    scan_on_push = true # push 時に既知の脆弱性を自動で調べる
  }
}
