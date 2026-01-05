set -e
if [[ "$1" != "create" && "$1" != "delete" ]]; then 
  echo "Please enter a valid commmand (create/delete <table>)"
  exit 1
fi

if [ -z "$2" ]
  then 
    echo "Please enter a valid table name"
    exit 1
fi

CLUSTER=rsc-aipo-swe-prd-db-tooki
DATABASE=prd

if [[ "$1" == "delete" ]]; then 
  query_id=$(aws redshift-data execute-statement --region ap-southeast-1 \
    --cluster-identifier $CLUSTER \
    --database $DATABASE \
    --sql "drop table $2" \
    --query 'Id' \
    --output text)
  aws redshift-data describe-statement --id $query_id
  exit 0
elif [[ "$1" == "create" ]]; then
  query_id=$(aws redshift-data execute-statement --region ap-southeast-1 \
    --cluster-identifier $CLUSTER \
    --database $DATABASE \
    --sql "CREATE TABLE $2(
      id BIGINT IDENTITY(1,1) NOT NULL,
      version VARCHAR(255) DEFAULT '0',
      user_id VARCHAR(255),
      metric_id VARCHAR(255),
      metric_name VARCHAR(255),
      metric_timestamp DATETIME,
      value_str VARCHAR(255),
      value_num FLOAT, 
      flag VARCHAR(255),
      attributes VARCHAR(255),
      timestamp DATETIME NOT NULL DEFAULT(GETDATE()) SORTKEY
    )" \
    --query 'Id' \
    --output text)
  aws redshift-data describe-statement --id $query_id
fi