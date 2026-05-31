#!/bin/bash
# Health check script for CloudWatch monitoring
set -e

APP_URL="${1:-http://localhost:3000}"
HEALTH_ENDPOINT="$APP_URL/health"
METRICS_ENDPOINT="$APP_URL/metrics"
NAMESPACE="CICD/Application"

# Get instance ID
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)

# Function to send metric to CloudWatch
send_metric() {
    local metric_name=$1
    local value=$2
    local unit=${3:-None}
    
    aws cloudwatch put-metric-data \
        --namespace "$NAMESPACE" \
        --metric-name "$metric_name" \
        --value "$value" \
        --unit "$unit" \
        --dimensions Instance=$INSTANCE_ID
}

# Check if application is running
if ! systemctl is-active --quiet cicd-app; then
    echo "Application is not running"
    send_metric "ApplicationStatus" 0
    send_metric "HealthCheckFailed" 1
    exit 1
fi

# Perform health check
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" $HEALTH_ENDPOINT)

if [ "$HTTP_CODE" == "200" ]; then
    echo "Health check passed (HTTP $HTTP_CODE)"
    send_metric "ApplicationStatus" 1
    send_metric "HealthCheckSuccess" 1
    
    # Get detailed metrics
    METRICS=$(curl -s $METRICS_ENDPOINT)
    
    # Extract and send uptime
    UPTIME=$(echo $METRICS | jq -r '.uptime // 0')
    send_metric "ApplicationUptime" "$UPTIME" "Seconds"
    
    # Extract and send memory usage
    MEMORY_USED=$(echo $METRICS | jq -r '.memory.heapUsed // 0')
    MEMORY_TOTAL=$(echo $METRICS | jq -r '.memory.heapTotal // 0')
    
    if [ "$MEMORY_TOTAL" -gt 0 ]; then
        MEMORY_PERCENT=$(echo "scale=2; ($MEMORY_USED / $MEMORY_TOTAL) * 100" | bc)
        send_metric "MemoryUsagePercent" "$MEMORY_PERCENT" "Percent"
    fi
    
    # Check response time
    RESPONSE_TIME=$(curl -s -o /dev/null -w "%{time_total}" $HEALTH_ENDPOINT)
    RESPONSE_TIME_MS=$(echo "$RESPONSE_TIME * 1000" | bc)
    send_metric "ResponseTime" "$RESPONSE_TIME_MS" "Milliseconds"
    
    exit 0
else
    echo "Health check failed (HTTP $HTTP_CODE)"
    send_metric "ApplicationStatus" 0
    send_metric "HealthCheckFailed" 1
    exit 1
fi
