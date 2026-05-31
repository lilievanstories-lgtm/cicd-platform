# Architecture Documentation

## System Architecture Overview

The Intelligent CI/CD Platform is built on AWS cloud infrastructure using a microservices approach with automated deployment and monitoring capabilities.

## High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────────┐
│                           Developer Workflow                          │
│                                                                        │
│  Developer → Git Commit → GitHub Push → Webhook Trigger               │
└────────────────────────┬─────────────────────────────────────────────┘
                         │
                         ▼
┌──────────────────────────────────────────────────────────────────────┐
│                     AWS CodePipeline (Orchestration)                  │
│                                                                        │
│  ┌────────────┐      ┌────────────┐      ┌────────────┐             │
│  │   Source   │  →   │   Build    │  →   │   Deploy   │             │
│  │   Stage    │      │   Stage    │      │   Stage    │             │
│  └────────────┘      └────────────┘      └────────────┘             │
│       │                    │                    │                      │
│       │                    │                    │                      │
│       ▼                    ▼                    ▼                      │
│   GitHub API         AWS CodeBuild      Deployment Scripts            │
└──────────────────────────────────────────────────────────────────────┘
                                                  │
                                                  ▼
┌──────────────────────────────────────────────────────────────────────┐
│                     Amazon S3 (Artifact Storage)                      │
│                                                                        │
│  • Build artifacts (.zip packages)                                    │
│  • Deployment metadata (JSON)                                         │
│  • Version history                                                    │
│  • Backup copies                                                      │
└──────────────────────────┬───────────────────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────────────────┐
│                    Amazon EC2 (Application Server)                    │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────┐      │
│  │  Node.js Application                                        │      │
│  │  • Express Web Server                                       │      │
│  │  • Health Check Endpoints                                   │      │
│  │  • Version Information API                                  │      │
│  │  • Metrics Collection                                       │      │
│  └────────────────────────────────────────────────────────────┘      │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────┐      │
│  │  Deployment System                                          │      │
│  │  • Systemd service manager                                  │      │
│  │  • Backup rotation                                          │      │
│  │  • Health check cron job                                    │      │
│  │  • CloudWatch agent                                         │      │
│  └────────────────────────────────────────────────────────────┘      │
└────────────────────────────┬─────────────────────────────────────────┘
                             │
                             ▼
┌──────────────────────────────────────────────────────────────────────┐
│                  Amazon CloudWatch (Monitoring & Alerting)            │
│                                                                        │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐      │
│  │  Metrics        │  │  Logs           │  │  Alarms         │      │
│  │  • Health       │  │  • Deployment   │  │  • Health fail  │      │
│  │  • Performance  │  │  • Application  │  │  • Deploy fail  │      │
│  │  • System       │  │  • Rollback     │  │  • High memory  │      │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘      │
└────────────────────────────┬─────────────────────────────────────────┘
                             │
                             ▼
┌──────────────────────────────────────────────────────────────────────┐
│                  Amazon SNS (Notifications)                           │
│                                                                        │
│  • Deployment success/failure alerts                                  │
│  • Rollback notifications                                             │
│  • CloudWatch alarm triggers                                          │
│  • Email notifications to team                                        │
└──────────────────────────────────────────────────────────────────────┘
```

## Component Details

### 1. Source Control (GitHub)

**Purpose**: Version control and trigger for CI/CD pipeline

**Key Features**:
- Git repository hosting
- Webhook integration with CodePipeline
- Branch protection
- Pull request workflows

**Integration Points**:
- CodePipeline source stage
- GitHub Personal Access Token for authentication

### 2. CI/CD Orchestration (AWS CodePipeline)

**Purpose**: Orchestrates the entire deployment workflow

**Pipeline Stages**:

1. **Source Stage**
   - Monitors GitHub repository
   - Triggers on commits to main branch
   - Downloads source code
   - Outputs: Source artifact

2. **Build Stage**
   - Runs AWS CodeBuild
   - Executes buildspec.yml
   - Runs automated tests
   - Creates deployment package
   - Outputs: Build artifact

3. **Deploy Stage** (Manual or Automated)
   - Downloads artifact from S3
   - Executes deployment scripts
   - Updates EC2 instance
   - Verifies deployment

**IAM Permissions**:
- S3 read/write for artifacts
- CodeBuild execution
- CloudWatch logging

### 3. Build System (AWS CodeBuild)

**Purpose**: Builds and tests the application

**Build Process** (`buildspec.yml`):

```yaml
Install Phase:
  - Set up Node.js runtime
  - Install npm dependencies

Pre-Build Phase:
  - Environment variable setup
  - Version string generation
  - Pre-build validation

Build Phase:
  - Run npm test
  - Create deployment package
  - Generate metadata

Post-Build Phase:
  - Upload to S3
  - Create version record
  - Publish metrics
```

**Build Environment**:
- Docker container: `aws/codebuild/standard:5.0`
- Node.js 14
- Linux-based

**Outputs**:
- Deployment ZIP file
- Deployment metadata JSON
- Build logs

### 4. Artifact Storage (Amazon S3)

**Purpose**: Stores build artifacts and deployment packages

**Bucket Structure**:
```
s3://cicd-artifacts-{account-id}/
├── builds/
│   ├── deployment-v1.0.0.zip
│   ├── deployment-v1.0.1.zip
│   └── deployment-v1.0.2.zip
├── metadata/
│   ├── deployment-v1.0.0.json
│   ├── deployment-v1.0.1.json
│   └── deployment-v1.0.2.json
└── backups/
    └── previous-versions/
```

**Features**:
- Versioning enabled
- Lifecycle policies (30-day retention)
- Encryption at rest
- Access logging

### 5. Application Server (Amazon EC2)

**Purpose**: Hosts the Node.js application

**Instance Configuration**:
- Instance Type: t2.micro
- AMI: Amazon Linux 2
- Storage: 8 GB EBS (gp2)
- Network: Public subnet with Internet Gateway

**Security**:
- Security Group:
  - Port 22 (SSH)
  - Port 3000 (Application)
  - Port 80 (HTTP)
- IAM Role with permissions for:
  - S3 artifact access
  - CloudWatch metrics
  - SSM Parameter Store

**Application Stack**:
```
┌─────────────────────────────┐
│  Systemd Service Manager    │
│  (cicd-app.service)         │
└──────────┬──────────────────┘
           │
           ▼
┌─────────────────────────────┐
│  Node.js Application        │
│  (Express Server)           │
│  Port: 3000                 │
└──────────┬──────────────────┘
           │
           ▼
┌─────────────────────────────┐
│  File System                │
│  /opt/cicd-app/             │
│  /opt/cicd-app-backups/     │
└─────────────────────────────┘
```

### 6. Monitoring System (Amazon CloudWatch)

**Purpose**: Monitors application health and system metrics

**Metrics Collected**:

**Application Metrics** (`CICD/Application` namespace):
- `HealthCheckSuccess`: Successful health checks
- `HealthCheckFailed`: Failed health checks
- `ResponseTime`: API response time (ms)
- `ApplicationUptime`: Application uptime (seconds)
- `MemoryUsagePercent`: Memory usage percentage

**Deployment Metrics** (`CICD/Deployment` namespace):
- `DeploymentSuccess`: Successful deployments
- `DeploymentFailure`: Failed deployments
- `RollbackSuccess`: Successful rollbacks

**System Metrics** (`CICD/System` namespace):
- `CPU_IDLE`: CPU idle percentage
- `MEM_USED`: Memory usage percentage
- `DISK_USED`: Disk usage percentage

**CloudWatch Alarms**:

1. **HealthCheckAlarm**
   - Triggers: 2 failed health checks in 10 minutes
   - Action: SNS notification

2. **DeploymentFailureAlarm**
   - Triggers: Any deployment failure
   - Action: SNS notification + rollback trigger

3. **HighMemoryAlarm**
   - Triggers: Memory > 80% for 10 minutes
   - Action: SNS notification

**Log Groups**:
- `/cicd/deployment`: Deployment logs
- `/cicd/rollback`: Rollback logs
- `/cicd/application`: Application logs

### 7. Notification System (Amazon SNS)

**Purpose**: Sends alerts and notifications

**Topics**:
- `CICD-Deployment-Notifications`: All deployment events

**Subscriptions**:
- Email notifications to team
- Future: Slack, PagerDuty integration

**Message Types**:
- Deployment success
- Deployment failure
- Rollback execution
- CloudWatch alarms

## Data Flow

### Deployment Flow

```
1. Developer commits code
   ↓
2. GitHub webhook triggers CodePipeline
   ↓
3. CodePipeline starts Source stage
   ↓
4. Source code downloaded to S3
   ↓
5. Build stage triggers CodeBuild
   ↓
6. CodeBuild runs tests and builds package
   ↓
7. Build artifact uploaded to S3
   ↓
8. Deployment script downloads from S3
   ↓
9. Application deployed to EC2
   ↓
10. Health check validates deployment
   ↓
11. Metrics sent to CloudWatch
   ↓
12. SNS notification sent
```

### Rollback Flow

```
1. Health check failure detected
   ↓
2. CloudWatch alarm triggered
   ↓
3. SNS notification sent
   ↓
4. Rollback script executed
   ↓
5. Application stopped
   ↓
6. Previous version restored from backup
   ↓
7. Application restarted
   ↓
8. Health check verification
   ↓
9. Rollback metrics sent to CloudWatch
   ↓
10. SNS notification: rollback complete
```

## Deployment Process

### Backup Strategy

**Pre-Deployment**:
1. Current application directory copied to backup location
2. Timestamp added to backup name
3. Current VERSION file included
4. Old backups cleaned (keep last 5)

**Backup Location**: `/opt/cicd-app-backups/`

**Backup Naming**: `backup-YYYYMMDD-HHMMSS/`

### Version Management

**Version Format**: `{git-commit-hash}-{timestamp}`

Example: `a1b2c3d-20240101-120000`

**Version Storage**:
- S3: In deployment metadata
- EC2: In VERSION file
- Application: As environment variable

### Health Check Strategy

**Check Frequency**: Every 5 minutes (cron job)

**Health Check Process**:
1. HTTP GET to `/health` endpoint
2. Verify 200 status code
3. Parse response for version info
4. Measure response time
5. Send metrics to CloudWatch

**Failure Threshold**: 2 consecutive failures

## Security Architecture

### Network Security

```
Internet
    │
    ▼
┌───────────────────┐
│  Security Group   │
│  • Port 22: SSH   │
│  • Port 3000      │
│  • Port 80        │
└────────┬──────────┘
         │
         ▼
┌───────────────────┐
│  EC2 Instance     │
│  (Private)        │
└───────────────────┘
```

### IAM Security

**Principle of Least Privilege**:

- **EC2 Role**: Only S3 read, CloudWatch write, SSM read
- **CodeBuild Role**: Only S3 write, CloudWatch logs
- **CodePipeline Role**: Orchestration permissions only

### Data Security

- **S3 Encryption**: AES-256 at rest
- **HTTPS**: All API calls use TLS
- **Secrets**: Stored in Parameter Store
- **Access Logs**: All S3 and CloudWatch access logged

## Scalability Considerations

### Current Limits

- Single EC2 instance
- No load balancer
- Regional deployment

### Scaling Path

**Horizontal Scaling**:
1. Add Application Load Balancer
2. Create Auto Scaling Group
3. Deploy across multiple AZs
4. Add RDS for database tier

**Vertical Scaling**:
1. Increase instance size (t2.small → t2.medium)
2. Add more memory/CPU as needed

## Disaster Recovery

### Recovery Point Objective (RPO)

- **Code**: ~0 (Git history)
- **Application State**: ~5 minutes (last backup)
- **Metrics**: ~0 (CloudWatch retention)

### Recovery Time Objective (RTO)

- **Single instance failure**: ~5 minutes (rollback)
- **Region failure**: ~30 minutes (manual failover)
- **Complete rebuild**: ~20 minutes (CloudFormation)

### Backup Strategy

- **Code**: GitHub (infinite retention)
- **Application**: 5 rolling backups on EC2
- **Artifacts**: S3 with 30-day lifecycle
- **Metrics**: CloudWatch (30-day retention)

## Cost Optimization

### Cost Breakdown

- EC2: Fixed cost ($8.50/month for t2.micro)
- S3: Variable (~ $0.023/GB)
- CloudWatch: Fixed base + custom metrics
- CodePipeline: First pipeline free
- CodeBuild: Pay per build minute (free tier available)

### Optimization Strategies

1. Use Reserved Instances for EC2 (save 30-40%)
2. Set S3 lifecycle policies
3. Minimize CloudWatch custom metrics
4. Efficient build process (reduce build time)
5. Use S3 Intelligent-Tiering

## Monitoring and Observability

### Key Performance Indicators (KPIs)

- **Deployment Frequency**: Deployments per day
- **Lead Time**: Commit to production time
- **Mean Time to Recovery (MTTR)**: Average rollback time
- **Change Failure Rate**: Failed deployments / total deployments

### Dashboards

- **Real-time**: Health status, current version
- **Historical**: Deployment trends, success rates
- **Performance**: Response times, uptime percentage
- **System**: CPU, memory, disk usage

## Future Enhancements

1. **Container Support**: Migrate to ECS/EKS
2. **Multi-Region**: Deploy across regions
3. **Blue-Green Deployment**: Zero-downtime deployments
4. **Canary Releases**: Gradual rollout
5. **Advanced Monitoring**: APM tools (X-Ray, DataDog)
6. **Cost Analysis**: AWS Cost Explorer integration
7. **Compliance**: AWS Config rules
8. **Advanced Security**: WAF, GuardDuty

---

This architecture provides a solid foundation for a production-grade CI/CD platform while remaining simple enough for educational purposes.
