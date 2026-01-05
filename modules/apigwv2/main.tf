data "aws_caller_identity" "current" {}

locals {
  wafv2_webacl_arn = "arn:aws:wafv2:ap-southeast-1:${data.aws_caller_identity.current.account_id}:regional/webacl/waf-aipo-cloud-dev-regional-public-access/029b706a-6f6c-4750-9e5f-278c772525b9"
}

resource "aws_apigatewayv2_api" "v2_api" {
  name          = var.apigwv2_name
  description   = "Tooki Metrics Backend"
  protocol_type = "HTTP"
  cors_configuration {
    allow_origins = [
      "https://app.sal-dev.aipo-imda.net",
      "https://app.sal-stg.aipo-imda.net",
      "https://local.sal-dev.aipo-imda.net:3001"
    ]
    allow_methods = ["POST", "GET", "PUT"]
    allow_headers = ["content-type"]
  }
  tags = {
    Name = var.apigwv2_name
  }
}

# /metric ANY -------------------------------------------------------------------------------------
resource "aws_apigatewayv2_integration" "metric_api" {
  api_id           = aws_apigatewayv2_api.v2_api.id
  integration_type = "AWS_PROXY"

  connection_type      = "INTERNET"
  integration_method   = "POST"
  integration_uri      = var.metric_api_fn_arn
  passthrough_behavior = "WHEN_NO_MATCH"
}

resource "aws_apigatewayv2_route" "metric" {
  api_id    = aws_apigatewayv2_api.v2_api.id
  route_key = "ANY /metric"

  target = "integrations/${aws_apigatewayv2_integration.metric_api.id}"
}

resource "aws_lambda_permission" "allow_apigwv2" {
  statement_id  = "AllowTookiApiGw"
  action        = "lambda:InvokeFunction"
  function_name = var.metric_api_fn_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "arn:aws:execute-api:ap-southeast-1:${data.aws_caller_identity.current.account_id}:${aws_apigatewayv2_api.v2_api.id}/*"
}
# -------------------------------------------------------------------------------------------------

resource "aws_apigatewayv2_stage" "prd_stage" {
  api_id      = aws_apigatewayv2_api.v2_api.id
  name        = "prd"
  auto_deploy = true

  default_route_settings {
    throttling_burst_limit = 30
    throttling_rate_limit  = 50
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.prd_stage_logs.arn
    format = join(", ", [
      "{\"requestId\":\"$context.requestId\"",
      "\"ip\": \"$context.identity.sourceIp\"",
      "\"requestTime\":\"$context.requestTime\"",
      "\"httpMethod\":\"$context.httpMethod\"",
      "\"routeKey\":\"$context.routeKey\"",
      "\"status\":\"$context.status\"",
      "\"protocol\":\"$context.protocol\"",
      "\"responseLength\":\"$context.responseLength\"",
      "\"errMsg\":\"$context.error.message\"",
      "\"errType\":\"$context.error.responseType\"",
      "\"authError\":\"$context.authorizer.error\"",
      "\"integrationErrorMessage\":\"$context.integrationErrorMessage\"",
      "\"intStatus\":\"$context.integration.status\"}"
    ])

  }
}

resource "aws_cloudwatch_log_group" "prd_stage_logs" {
  name              = "/aws/lambda/${var.apigwv2_name}"
  retention_in_days = 7
}

resource "aws_apigatewayv2_deployment" "deployment" {
  api_id      = aws_apigatewayv2_api.v2_api.id
  description = "Prd deployment"

  lifecycle {
    create_before_destroy = true
  }

  triggers = {
    redeployment = md5(join(",", tolist([
      jsonencode(aws_apigatewayv2_integration.metric_api)
    ])))
  }

  depends_on = [aws_apigatewayv2_route.metric]
}

resource "aws_apigatewayv2_domain_name" "custom_domain" {
  domain_name = var.api_url

  domain_name_configuration {
    certificate_arn = var.acm_cert_arn
    endpoint_type   = "REGIONAL"
    security_policy = "TLS_1_2"
  }
}

resource "aws_apigatewayv2_api_mapping" "domain_apigwv2_map" {
  api_id      = aws_apigatewayv2_api.v2_api.id
  domain_name = aws_apigatewayv2_domain_name.custom_domain.id
  stage       = aws_apigatewayv2_stage.prd_stage.id
}

resource "aws_route53_record" "record" {
  zone_id = "Z050413454R3P36G4BXL"
  name    = var.api_url
  type    = "A"

  alias {
    name                   = aws_apigatewayv2_domain_name.custom_domain.domain_name_configuration[0].target_domain_name
    zone_id                = aws_apigatewayv2_domain_name.custom_domain.domain_name_configuration[0].hosted_zone_id
    evaluate_target_health = true
  }
}
