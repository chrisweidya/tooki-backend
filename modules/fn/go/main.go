package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"os"
	"strings"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"
	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/aws/session"
	"github.com/aws/aws-sdk-go/service/redshiftdataapiservice"
	"github.com/aws/aws-sdk-go/service/redshiftdataapiservice/redshiftdataapiserviceiface"
)

type Fn struct {
	RsClient redshiftdataapiserviceiface.RedshiftDataAPIServiceAPI
}

// Add metric groups (table name) here
var metricGroupIds = map[string]bool{
	"aipo_gptx_biz_metrics":       true,
	"aiss_gptl_data_metrics":      true,
	"aiss_gptl_benchmark_metrics": true,
	"aiss_gptl_qna_metrics":       true,
}

// Config
const dbName string = "prd"
const num_field string = "value_num"
const metric_group_id_field string = "metric_group_id"
const reqFieldsUserError string = "missing required metric properties or invalid values (empty string?)"
const invalidFieldsUserError string = "invalid metric properties"

var clusterId = os.Getenv("CLUSTER_ID")
var dbUser = os.Getenv("DB_USER")
var reqFields = [...]string{
	metric_group_id_field,
	"version",
	"metric_name",
}
var fields = map[string]bool{
	metric_group_id_field: true,
	"version":             true,
	"metric_name":         true,
	"user_id":             true,
	"metric_id":           true,
	"metric_timestamp":    true,
	"value_str":           true,
	num_field:             true,
	"flag":                true,
	"attributes":          true,
}

var fn Fn

// Lambda response creator
func createRes(bodyStr string, statusCode int) events.APIGatewayProxyResponse {
	return events.APIGatewayProxyResponse{
		Body:       fmt.Sprint(bodyStr),
		StatusCode: statusCode,
	}
}

// Checks if required payload properties are present
func validatereqFields(metricPayload map[string]any) error {
	for _, metricProp := range reqFields {
		if metricPayload[metricProp] == nil {
			log.Printf("Req property: %s not found.", metricProp)
			return errors.New(reqFieldsUserError)
		}
	}
	return nil
}

// Validates metric_group_id value and initialises query
func processMetricGroup(
	metricPayload map[string]any,
	frontSb *strings.Builder,
	backSb *strings.Builder,
) error {
	table_id := metricPayload[metric_group_id_field]
	t, ok := table_id.(string)
	if !ok {
		log.Printf("metric_group_id is not a string")
		return errors.New(invalidFieldsUserError)
	}
	if _, ok := metricGroupIds[t]; !ok {
		log.Printf("invalid metric_group_id")
		return errors.New(reqFieldsUserError)
	}
	frontSb.WriteString("INSERT INTO ")
	frontSb.WriteString(t)
	frontSb.WriteString(" (")
	backSb.WriteString(" values (")
	delete(metricPayload, metric_group_id_field)
	return nil
}

// Processes metric payload and builds the query str
func processMetrics(
	metricPayload map[string]any,
	parameters *[]*redshiftdataapiservice.SqlParameter,
	frontSb *strings.Builder,
	backSb *strings.Builder,
) error {
	columns := []string{}

	if num, ok := metricPayload[num_field]; ok {
		columns = append(columns, num_field)
		*parameters = append(*parameters, &redshiftdataapiservice.SqlParameter{
			Name:  aws.String(num_field),
			Value: aws.String(fmt.Sprintf("%.5f", num)),
		})
		delete(metricPayload, num_field)
	}

	for key, val := range metricPayload {
		if _, ok := fields[key]; !ok {
			log.Printf("Invalid property: %s", key)
			return errors.New(reqFieldsUserError)
		}

		metricValStr, isStr := val.(string)
		if !isStr {
			log.Printf("Property %s not a string: %+v", key, val)
			return errors.New(reqFieldsUserError)
		}
		if len(metricValStr) == 0 {
			log.Printf("Property %s is an empty string: %+v", key, val)
			return errors.New(reqFieldsUserError)
		}
		columns = append(columns, key)
		*parameters = append(*parameters, &redshiftdataapiservice.SqlParameter{
			Name:  aws.String(key),
			Value: aws.String(metricValStr),
		})
	}

	frontSb.WriteString(strings.Join(columns, ", "))
	frontSb.WriteString(")")
	backSb.WriteString(":")
	backSb.WriteString(strings.Join(columns, ", :"))

	return nil
}

func (fn *Fn) Handler(request events.APIGatewayProxyRequest) (events.APIGatewayProxyResponse, error) {
	var metricPayload map[string]any
	var parameters []*redshiftdataapiservice.SqlParameter
	var queryFront strings.Builder
	var queryBack strings.Builder
	log.Printf("Processing lambda request body: %s\n", request.Body)

	if err := json.Unmarshal([]byte(request.Body), &metricPayload); err != nil {
		log.Printf("Json error: %+v", err)
		return createRes(err.Error(), 400), nil
	}
	if err := validatereqFields(metricPayload); err != nil {
		return createRes(err.Error(), 400), nil
	}
	if err := processMetricGroup(metricPayload, &queryFront, &queryBack); err != nil {
		return createRes(err.Error(), 400), nil
	}
	if err := processMetrics(metricPayload, &parameters, &queryFront, &queryBack); err != nil {
		return createRes(err.Error(), 400), nil
	}

	// Stitches query
	queryFront.WriteString(queryBack.String())
	queryFront.WriteString(")")
	query := queryFront.String()

	// Asynchronous fire without waiting for result
	queryReq, err := fn.RsClient.ExecuteStatement(&redshiftdataapiservice.ExecuteStatementInput{
		ClusterIdentifier: aws.String(clusterId),
		DbUser:            aws.String(dbUser),
		Database:          aws.String(dbName),
		Sql:               aws.String(query),
		Parameters:        parameters,
	})
	log.Printf("Query request Id: %s", *queryReq.Id)
	if err != nil {
		return createRes(err.Error(), 400), nil
	}

	// To enable in-lambda debugging of query id, uncomment below and check cloudwatch logs
	/*
		time.Sleep(1 * time.Second)
		req, err := fn.RsClient.DescribeStatement(&redshiftdataapiservice.DescribeStatementInput{
			Id: queryReq.Id,
		})
		if err != nil {
			log.Printf("Error Desc Err %s", err.Error())
		}
		log.Printf("DESC Req %+v", req)
	*/

	return createRes("submitted", 200), nil
}

func main() {
	config := aws.Config{Region: aws.String("ap-southeast-1")}
	session := session.Must(session.NewSession(&config))
	fn = Fn{RsClient: redshiftdataapiservice.New(session)}

	lambda.Start(fn.Handler)
}
