build:
	$(MAKE) -C modules/fn/go build
test:
	$(MAKE) -C modules/fn/go test
test-coverage:
	$(MAKE) -C modules/fn/go test-coverage
lint:
	$(MAKE) -C modules/fn/go lint
init:
	terraform init -backend-config=env/prd.tfbackend
plan:
	terraform plan -var-file=env/prd.tfvars
apply:
	make build -B
	terraform apply -var-file=env/prd.tfvars
destroy:
	terraform destroy -var-file=env/prd.tfvars
