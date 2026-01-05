# Tooki Backend

Collect AIPO metrics via API. Check openapi.yml for endpoint description.

# Setup

## AWS credentials

Select your profile via `export AWS_PROFILE=<user>`. Terraform and aws-sdk uses this when it runs locally. Ensure that this credential has the required permission to deploy the resources and run the Fn code locally for development/testing (if needed).

## Libraries

- Terraform (>= 1.3.6)
- go 1.24

# Build go binary

`make build`

# Go linting

`make lint`

# Go testing with coverage

`make test-coverage`

# Plan/Deploy Using Terraform

`make init`

`make plan`

`make apply`

# Resources Deployed

1. API Gateway

- 1 prd stage
- /metric ANY

2. 1 Lambda functions with log group
3. 1 IAM Role
