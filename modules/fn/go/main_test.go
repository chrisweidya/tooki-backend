package main

import (
	"encoding/json"
	"testing"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/service/redshiftdataapiservice"
	"github.com/aws/aws-sdk-go/service/redshiftdataapiservice/redshiftdataapiserviceiface"
)

type mockedRsClient struct {
	redshiftdataapiserviceiface.RedshiftDataAPIServiceAPI
}

func (rsClient mockedRsClient) ExecuteStatement(*redshiftdataapiservice.ExecuteStatementInput) (*redshiftdataapiservice.ExecuteStatementOutput, error) {
	return &redshiftdataapiservice.ExecuteStatementOutput{
		Id: aws.String("Query123"),
	}, nil
}
func (rsClient mockedRsClient) DescribeStatement(*redshiftdataapiservice.DescribeStatementInput) (*redshiftdataapiservice.DescribeStatementOutput, error) {
	return &redshiftdataapiservice.DescribeStatementOutput{
		Id: aws.String("Describe output"),
	}, nil
}
func TestMain1(t *testing.T) {
	payload, err := json.Marshal(map[string]any{
		"metric_group_id":  "aipo_gptx_biz_metrics",
		"version":          "0",
		"user_id":          "user123",
		"metric_id":        "meid123",
		"metric_name":      "mname",
		"metric_timestamp": "Dec 25,2022 18:20",
		"value_num":        100,
		"flag":             "flag",
		"attributes":       "24324",
	})
	if err != nil {
		panic("json error")
	}

	fn := Fn{RsClient: mockedRsClient{}}
	got, _ := fn.Handler(events.APIGatewayProxyRequest{Body: string(payload)})
	got_body := got.Body
	want := "submitted"

	if got_body != want {
		t.Errorf("got %q, wanted %q", got_body, want)
	}
}

func TestEmptyMetric(t *testing.T) {
	payload, err := json.Marshal(map[string]any{
		"version":         "0ff2f8e2",
		"metric_group_id": "aiss_gptl_data_metrics",
		"metric_id":       "",
		"metric_name":     "segment_generation_duration",
		"value_num":       20.168,
		"value_str":       "Facts",
		"attributes":      "{\"generation_time\": 20.168, \"postprocessing_time\": 0.0}",
		"flag":            "GLS-455-ensure-online-and-offline-json-segmentation-are-consistent",
	})
	if err != nil {
		panic("json error")
	}

	fn := Fn{RsClient: mockedRsClient{}}
	got, _ := fn.Handler(events.APIGatewayProxyRequest{Body: string(payload)})
	got_body := got.Body
	want := reqFieldsUserError

	if got_body != want {
		t.Errorf("got %q, wanted %q", got_body, want)
	}
}
