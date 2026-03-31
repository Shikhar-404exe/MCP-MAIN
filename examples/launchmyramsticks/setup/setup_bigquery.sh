#!/bin/bash

PROJECT_ID=$(gcloud config get-value project)
DATASET_NAME="ram_stick_seller"
LOCATION="US"

# Generate bucket name if not provided
if [ -z "$1" ]; then
    BUCKET_NAME="gs://mcp-ramstick-data-$PROJECT_ID"
    echo "No bucket provided. Using default: $BUCKET_NAME"
else
    BUCKET_NAME=$1
fi

echo "----------------------------------------------------------------"
echo "MCP RAM Stick Seller Demo Setup"
echo "Project: $PROJECT_ID"
echo "Dataset: $DATASET_NAME"
echo "Bucket:  $BUCKET_NAME"
echo "----------------------------------------------------------------"

# 1. Create Bucket if it doesn't exist
echo "[1/7] Checking bucket $BUCKET_NAME..."
if gcloud storage buckets describe $BUCKET_NAME >/dev/null 2>&1; then
    echo "      Bucket already exists."
else
    echo "      Creating bucket $BUCKET_NAME..."
    gcloud storage buckets create $BUCKET_NAME --location=$LOCATION
fi

# 2. Upload Data
echo "[2/7] Uploading data to $BUCKET_NAME..."
gcloud storage cp data/*.csv $BUCKET_NAME

# 3. Create Dataset
echo "[3/7] Creating Dataset '$DATASET_NAME'..."
if bq show "$PROJECT_ID:$DATASET_NAME" >/dev/null 2>&1; then
    echo "      Dataset already exists. Skipping creation."
else    
    bq mk --location=$LOCATION --dataset \
        --description "$DATASET_DESCRIPTION" \
        "$PROJECT_ID:$DATASET_NAME"
    echo "      Dataset created."
fi

# 4. Create Demographics Table
#!/bin/bash

echo "Creating and loading RAM stick dataset tables..."

echo "[1/4] ram_prices"
bq query --use_legacy_sql=false 
"CREATE OR REPLACE TABLE `$PROJECT_ID.$DATASET_NAME.ram_prices` (
state STRING,
city STRING,
ddr4_price FLOAT64,
ddr5_price FLOAT64,
last_updated DATE
);"

bq load --source_format=CSV --skip_leading_rows=1 --replace 
$PROJECT_ID:$DATASET_NAME.ram_prices 
$BUCKET_NAME/ram_prices.csv

echo "[2/4] ram_demand_trends"
bq query --use_legacy_sql=false 
"CREATE OR REPLACE TABLE `$PROJECT_ID.$DATASET_NAME.ram_demand_trends` (
state STRING,
month STRING,
avg_ddr4_price FLOAT64,
avg_ddr5_price FLOAT64
);"

bq load --source_format=CSV --skip_leading_rows=1 --replace 
$PROJECT_ID:$DATASET_NAME.ram_demand_trends 
$BUCKET_NAME/ram_demand_trends.csv

echo "[3/4] ram_sales_history"
bq query --use_legacy_sql=false 
"CREATE OR REPLACE TABLE `$PROJECT_ID.$DATASET_NAME.ram_sales_history` (
state STRING,
ram_type STRING,
monthly_sales FLOAT64,
year INT64
);"

bq load --source_format=CSV --skip_leading_rows=1 --replace 
$PROJECT_ID:$DATASET_NAME.ram_sales_history 
$BUCKET_NAME/ram_sales_history.csv

echo "[4/4] competitor_prices"
bq query --use_legacy_sql=false 
"CREATE OR REPLACE TABLE `$PROJECT_ID.$DATASET_NAME.competitor_prices` (
state STRING,
ddr4_price FLOAT64,
ddr5_price FLOAT64
);"

bq load --source_format=CSV --skip_leading_rows=1 --replace 
$PROJECT_ID:$DATASET_NAME.competitor_prices 
$BUCKET_NAME/competitor_prices.csv

echo "All tables created and data loaded successfully!"

echo "----------------------------------------------------------------"
echo "Setup Complete!"
echo "----------------------------------------------------------------"
