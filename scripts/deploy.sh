#!/bin/bash
# Deployment script for EC2 instances
set -e

echo "========================================="
echo "Starting Deployment Process"
echo "========================================="

# Configuration
APP_DIR="/opt/cicd-app"
BACKUP_DIR="/opt/cicd-app-backups"
LOG_FILE="/var/log/cicd-deployment.log"
MAX_BACKUPS=5

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a $LOG_FILE
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1" | tee -a $LOG_FILE
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1" | tee -a $LOG_FILE
}

# Read version from VERSION file
if [ -f "VERSION" ]; then
    VERSION=$(cat VERSION)
    log "Deploying version: $VERSION"
else
    error "VERSION file not found"
    exit 1
fi

# Create directories if they don't exist
log "Setting up directories..."
sudo mkdir -p $APP_DIR
sudo mkdir -p $BACKUP_DIR
sudo mkdir -p $(dirname $LOG_FILE)

# Backup current version
if [ -d "$APP_DIR" ] && [ "$(ls -A $APP_DIR)" ]; then
    log "Backing up current version..."
    BACKUP_NAME="backup-$(date +%Y%m%d-%H%M%S)"
    sudo cp -r $APP_DIR $BACKUP_DIR/$BACKUP_NAME
    
    # Store current version info
    if [ -f "$APP_DIR/VERSION" ]; then
        sudo cp $APP_DIR/VERSION $BACKUP_DIR/$BACKUP_NAME/
    fi
    
    # Cleanup old backups (keep only last MAX_BACKUPS)
    log "Cleaning up old backups..."
    cd $BACKUP_DIR
    ls -t | tail -n +$((MAX_BACKUPS + 1)) | xargs -r sudo rm -rf
    cd - > /dev/null
    
    log "Backup created: $BACKUP_NAME"
fi

# Stop current application
log "Stopping current application..."
if sudo systemctl is-active --quiet cicd-app; then
    sudo systemctl stop cicd-app || warn "Failed to stop application gracefully"
fi

# Deploy new version
log "Deploying new version..."
sudo rm -rf $APP_DIR/*
sudo cp -r ./* $APP_DIR/

# Install dependencies
log "Installing dependencies..."
cd $APP_DIR
sudo npm install --production

# Set permissions
log "Setting permissions..."
sudo chown -R ec2-user:ec2-user $APP_DIR

# Create systemd service if it doesn't exist
if [ ! -f "/etc/systemd/system/cicd-app.service" ]; then
    log "Creating systemd service..."
    sudo tee /etc/systemd/system/cicd-app.service > /dev/null <<EOF
[Unit]
Description=CI/CD Demo Application
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=$APP_DIR
Environment="APP_VERSION=$VERSION"
Environment="PORT=3000"
ExecStart=/usr/bin/node app.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
    sudo systemctl daemon-reload
    sudo systemctl enable cicd-app
fi

# Update environment with new version
sudo systemctl set-environment APP_VERSION=$VERSION

# Start application
log "Starting application..."
sudo systemctl start cicd-app

# Wait for application to start
sleep 5

# Verify deployment
log "Verifying deployment..."
if sudo systemctl is-active --quiet cicd-app; then
    log "Application is running"
    
    # Check health endpoint
    if curl -f http://localhost:3000/health > /dev/null 2>&1; then
        log "Health check passed"
        
        # Send success metric to CloudWatch
        aws cloudwatch put-metric-data \
            --namespace "CICD/Deployment" \
            --metric-name DeploymentSuccess \
            --value 1 \
            --dimensions Version=$VERSION,Instance=$(ec2-metadata --instance-id | cut -d " " -f 2)
        
        log "========================================="
        log "Deployment completed successfully!"
        log "Version: $VERSION"
        log "========================================="
        exit 0
    else
        error "Health check failed"
        # Send failure metric to CloudWatch
        aws cloudwatch put-metric-data \
            --namespace "CICD/Deployment" \
            --metric-name DeploymentFailure \
            --value 1 \
            --dimensions Version=$VERSION,Instance=$(ec2-metadata --instance-id | cut -d " " -f 2)
        exit 1
    fi
else
    error "Application failed to start"
    exit 1
fi
