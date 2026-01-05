# Global Variable Definitions ===========================================================
variable "project_code" {
  type     = string
  nullable = false
}
variable "division" {
  type     = string
  nullable = false
}
variable "env" {
  type = string
  validation {
    condition     = contains(["dev", "stg", "prd"], var.env)
    error_message = "Allowed values are \"dev\", \"stg\", or \"prd\"."
  }
}
variable "tier" {
  type     = string
  nullable = false
}
variable "purpose" {
  type     = string
  nullable = false
}
variable "requestor" {
  type     = string
  nullable = false
}
variable "creator" {
  type     = string
  nullable = false
}
# =======================================================================================
variable "acm_cert_arn" {
  type     = string
  nullable = false
}
variable "api_url" {
  type     = string
  nullable = false
}
