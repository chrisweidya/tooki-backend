resource "aws_iam_role" "metric_api_fn_role" {
  name = var.metric_api_iamr_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      },
    ]
  })
  inline_policy {
    name = "inline_policy"
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Action = [
            "logs:CreateLogStream",
            "logs:PutLogEvents"
          ]
          Effect   = "Allow"
          Resource = "arn:aws:logs:ap-southeast-1:*:log-group:/aws/lambda/${var.fn_resource_names}:log-stream:*"
        },
        {
          Action = [
            "redshift:*",
            "redshift-data:*"
          ]
          Effect   = "Allow"
          Resource = "arn:aws:redshift:ap-southeast-1:052567997892:*:rsc-aipo-swe-*"
        },
        {
          Action = [
            "redshift-data:DescribeStatement"
          ]
          Effect   = "Allow"
          Resource = "*"
        },
      ]
    })
  }
  tags = {
    Name = var.metric_api_iamr_name
  }
}
