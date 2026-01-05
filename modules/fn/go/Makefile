build:
	GOOS=linux GOARCH=amd64 go build -v -ldflags '-s -w' -o build/bin/metric-api main.go

test-coverage:
	go test -coverprofile=coverage/coverage.out
	go tool cover -html=coverage/coverage.out -o coverage/coverage.html
	open coverage/coverage.html

test:
	go test

lint:
	golangci-lint run -v