# Please read this doc before making changes
# Ref: https://imda-dsl.atlassian.net/l/cp/0umwFx4F

provider "aws" {
  region = "ap-southeast-1"
  # Inject keys from pipeline here
  # access_key = AWS_ACCESS_KEY_ID
  # secret_key = AWS_SECRET_ACCESS_KEY
  default_tags {
    tags = {
      Agency-Code  = "imda"
      Project-Code = var.project_code
      Environment  = var.env
      Tier         = var.tier
      Terraform    = true
      Requestor    = var.requestor
      Creator      = var.creator
    }
  }
}

terraform {
  backend "s3" {}
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.45.0"
    }
  }
  required_version = ">= 1.3.6"
}

data "aws_caller_identity" "current" {}

locals {
  metric_api_iamr_name = format("iamr-%[1]s-%[2]s-%[3]s-%[4]s-%[5]s-fn", var.division, var.project_code, var.env, var.tier, var.purpose)
  fn_resource_names    = format("fn-%[1]s-%[2]s-%[3]s-%[4]s-%[5]s*", var.division, var.project_code, var.env, var.tier, var.purpose)
}
module "iamroles" {
  source               = "./modules/iamrole"
  metric_api_iamr_name = local.metric_api_iamr_name
  fn_resource_names    = local.fn_resource_names
}

locals {
  metric_api_fn_name = format("fn-%[1]s-%[2]s-%[3]s-%[4]s-%[5]s", var.division, var.project_code, var.env, var.tier, var.purpose)
}
module "fns" {
  source = "./modules/fn"
  # Other vars
  metric_api_fn_name = local.metric_api_fn_name
  role_arn           = module.iamroles.metric_api_fn_role_arn

}

module "apigwv2" {
  source       = "./modules/apigwv2"
  apigwv2_name = format("apigwv2-%[1]s-%[2]s-%[3]s-%[4]s-%[5]s", var.division, var.project_code, var.env, var.tier, var.purpose)
  # Other vars
  metric_api_fn_arn  = module.fns.metric_api_fn_arn
  metric_api_fn_name = module.fns.metric_api_fn_name
  acm_cert_arn       = var.acm_cert_arn
  api_url            = var.api_url

  depends_on = [module.fns]
}
