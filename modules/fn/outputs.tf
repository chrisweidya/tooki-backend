output "metric_api_fn_arn" {
  description = "Invoke ARN of /metric API function"
  value       = aws_lambda_function.metric_api.invoke_arn
}
output "metric_api_fn_name" {
  value = aws_lambda_function.metric_api.function_name
}
