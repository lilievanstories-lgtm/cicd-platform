#!/bin/bash
# Automatic rollback script
set -e

echo "========================================="
echo "Starting Rollback Process"
echo "========================================="

# Configuration
APP_DIR="/opt/cicd-app"
BACKUP_DIR="/opt/cicd-app-backups"
LOG_FILE="/var/log/cicd-rollback.log"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a $LOG_FILE
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1" | tee -a $LOG_FILE
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1" | tee -a $LOG_FILE
}

# Get instance ID for CloudWatch
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)

# Find the most recent backup
log "Looking for previous version..."
LATEST_BACKUP=$(ls -t $BACKUP_DIR | head -n 1)

if [ -z "$LATEST_BACKUP" ]; then
    error "No backup found! Cannot rollback."
    exit 1
fi

log "Found backup: $LATEST_BACKUP"

# Get version from backup
if [ -f "$BACKUP_DIR/$LATEST_BACKUP/VERSION" ]; then
    ROLLBACK_VERSION=$(cat $BACKUP_DIR/$LATEST_BACKUP/VERSION)
    log "Rolling back to version: $ROLLBACK_VERSION"
else
    warn "Version information not found in backup"
    ROLLBACK_VERSION="unknown"
fi

# Stop current application
log "Stopping current application..."
sudo systemctl stop cicd-app || warn "Failed to stop application"

# Remove failed deployment
log "Removing failed deployment..."
sudo rm -rf $APP_DIR/*

# Restore from backup
log "Restoring from backup..."
sudo cp -r $BACKUP_DIR/$LATEST_BACKUP/* $APP_DIR/

# Set permissions
sudo chown -R ec2-user:ec2-user $APP_DIR

# Update systemd environment
sudo systemctl set-environment APP_VERSION=$ROLLBACK_VERSION

# Start application
log "Starting application..."
sudo systemctl start cicd-app

# Wait for application to start
sleep 5

# Verify rollback
log "Verifying rollback..."
if sudo systemctl is-active --quiet cicd-app; then
    if curl -f http://localhost:3000/health > /dev/null 2>&1; then
        log "Rollback successful!"
        
        # Send rollback metric to CloudWatch
        aws cloudwatch put-metric-data \
            --namespace "CICD/Deployment" \
            --metric-name RollbackSuccess \
            --value 1 \
            --dimensions Version=$ROLLBACK_VERSION,Instance=$INSTANCE_ID
        
        # Send SNS notification
        TOPIC_ARN=$(aws ssm get-parameter --name /cicd/sns-topic-arn --query 'Parameter.Value' --output text 2>/dev/null || echo "")
        if [ -n "$TOPIC_ARN" ]; then
            aws sns publish \
                --topic-arn "$TOPIC_ARN" \
                --subject "Deployment Rollback Successful" \
                --message "Application rolled back to version $ROLLBACK_VERSION on instance $INSTANCE_ID"
        fi
        
        log "========================================="
        log "Rollback completed successfully!"
        log "Restored version: $ROLLBACK_VERSION"
        log "========================================="
        exit 0
    else
        error "Health check failed after rollback"
        exit 1
    fi
else
    error "Application failed to start after rollback"
    exit 1
fi
