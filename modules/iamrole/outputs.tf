output "metric_api_fn_role_arn" {
  description = "ARN of metric api lambda assumed role"
  value       = aws_iam_role.metric_api_fn_role.arn
}
