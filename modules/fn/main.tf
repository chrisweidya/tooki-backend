# /metric API lambda ----------------------------------------------------------------------------

data "archive_file" "lambda" {
  type        = "zip"
  source_dir  = "${path.module}/go/build/bin"
  output_path = "${path.module}/go/zip/metric-api.zip"
}

resource "aws_lambda_function" "metric_api" {
  function_name    = var.metric_api_fn_name
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  role             = var.role_arn
  handler          = "metric-api"
  runtime          = "go1.x"

  environment {
    variables = {
      DB_USER    = "exampleuser"
      CLUSTER_ID = "rsc-aipo-swe-prd-db-tooki"
    }
  }
  tags = {
    Name = var.metric_api_fn_name
  }

  depends_on = [
    aws_cloudwatch_log_group.metric_api_fn_log_group
  ]
}

resource "aws_cloudwatch_log_group" "metric_api_fn_log_group" {
  name              = "/aws/lambda/${var.metric_api_fn_name}"
  retention_in_days = 7
}
# -------------------------------------------------------------------------------------------------
