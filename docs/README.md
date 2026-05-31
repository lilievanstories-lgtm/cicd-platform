# Intelligent CI/CD Deployment & Rollback Platform

A comprehensive cloud-based CI/CD platform built on AWS that automatically deploys applications, monitors their health, and performs intelligent rollbacks when failures are detected.

## 🎯 Project Overview

This project implements a fully automated CI/CD pipeline with intelligent failure detection and automatic rollback capabilities. It demonstrates key cloud computing concepts including:

- **Automated Deployment**: Push code → automatic build → deployment to EC2
- **Continuous Monitoring**: Real-time health checks and performance metrics
- **Intelligent Rollback**: Automatic rollback to previous version on failure detection
- **Analytics Dashboard**: Comprehensive deployment analytics and version tracking

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         GitHub Repository                            │
│                    (Source Code & Triggers)                          │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       AWS CodePipeline                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │
│  │   Source     │→ │    Build     │→ │   Deploy     │              │
│  │   Stage      │  │   Stage      │  │   Stage      │              │
│  └──────────────┘  └──────────────┘  └──────────────┘              │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       AWS CodeBuild                                  │
│  • Runs tests                                                        │
│  • Builds application                                                │
│  • Creates deployment package                                        │
│  • Uploads to S3                                                     │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       Amazon S3                                      │
│  • Stores build artifacts                                            │
│  • Version tracking                                                  │
│  • Deployment metadata                                               │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       Amazon EC2                                     │
│  ┌────────────────────────────────────────────────────┐             │
│  │  Application Server                                 │             │
│  │  • Node.js Application                              │             │
│  │  • Health Check Endpoints                           │             │
│  │  • Version Tracking                                 │             │
│  └────────────────────────────────────────────────────┘             │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       Amazon CloudWatch                              │
│  • Health Monitoring                                                 │
│  • Performance Metrics                                               │
│  • Deployment Analytics                                              │
│  • Alarm Triggers                                                    │
└────────────────────────────┬────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    Automated Rollback System                         │
│  • Detects failures                                                  │
│  • Restores previous version                                         │
│  • Sends notifications                                               │
└─────────────────────────────────────────────────────────────────────┘
```

## ✨ Features

### 1. Automated Deployment Pipeline
- **Source Control Integration**: Automatically triggered by GitHub commits
- **Build Automation**: Runs tests and builds application packages
- **Deployment Automation**: Deploys to EC2 instances with zero downtime
- **Version Tracking**: Maintains complete history of all deployments

### 2. Intelligent Failure Detection
- **Health Check Monitoring**: Continuous endpoint health verification
- **Performance Metrics**: Tracks response time, uptime, and resource usage
- **CloudWatch Alarms**: Automatic alerts on failure conditions
- **Multi-level Validation**: Pre-deployment and post-deployment checks

### 3. Automatic Rollback Management
- **Failure Detection**: Identifies deployment failures immediately
- **Backup Management**: Maintains recent version backups
- **One-Click Rollback**: Automatically reverts to last known good version
- **Notification System**: SNS alerts for all rollback events

### 4. Deployment Analytics
- **Real-time Dashboard**: Visual analytics of deployment metrics
- **Success Rate Tracking**: Monitor deployment success/failure rates
- **Performance Trends**: Track response times and system health
- **Historical Data**: Complete audit trail of all deployments

### 5. Build Failure Monitoring
- **Test Execution**: Automated testing during build phase
- **Build Validation**: Pre-deployment verification
- **Error Reporting**: Detailed build failure logs
- **CloudWatch Integration**: Build metrics and logs

### 6. Version Tracking
- **Semantic Versioning**: Clear version identification
- **Deployment Metadata**: Complete deployment information
- **Version Comparison**: Compare versions and changes
- **Rollback History**: Track all version changes

## 📋 Prerequisites

Before deploying this platform, ensure you have:

1. **AWS Account** with appropriate permissions
2. **GitHub Account** with a repository for your code
3. **AWS CLI** installed and configured
4. **GitHub Personal Access Token** for CodePipeline integration
5. **EC2 Key Pair** for SSH access
6. **Basic knowledge** of:
   - AWS services (EC2, S3, CloudWatch, CodePipeline)
   - Linux/Bash scripting
   - Node.js (for the sample application)

## 🚀 Deployment Instructions

### Step 1: Clone the Repository

```bash
git clone <your-repo-url>
cd cicd-platform
```

### Step 2: Create GitHub Personal Access Token

1. Go to GitHub Settings → Developer settings → Personal access tokens
2. Generate new token with `repo` and `admin:repo_hook` permissions
3. Save the token securely (you'll need it for CloudFormation)

### Step 3: Create EC2 Key Pair

```bash
aws ec2 create-key-pair --key-name cicd-keypair --query 'KeyMaterial' --output text > cicd-keypair.pem
chmod 400 cicd-keypair.pem
```

### Step 4: Deploy CloudFormation Stack

```bash
aws cloudformation create-stack \
  --stack-name cicd-platform \
  --template-body file://infrastructure/cloudformation-template.yaml \
  --parameters \
    ParameterKey=GitHubRepo,ParameterValue=your-username/your-repo \
    ParameterKey=GitHubBranch,ParameterValue=main \
    ParameterKey=GitHubToken,ParameterValue=your-github-token \
    ParameterKey=KeyPairName,ParameterValue=cicd-keypair \
    ParameterKey=NotificationEmail,ParameterValue=your-email@example.com \
  --capabilities CAPABILITY_IAM
```

### Step 5: Monitor Stack Creation

```bash
aws cloudformation describe-stacks --stack-name cicd-platform --query 'Stacks[0].StackStatus'
```

Wait for status to become `CREATE_COMPLETE` (typically 10-15 minutes).

### Step 6: Get Stack Outputs

```bash
aws cloudformation describe-stacks --stack-name cicd-platform --query 'Stacks[0].Outputs'
```

Note the following outputs:
- **ApplicationURL**: URL to access your application
- **EC2PublicIP**: Public IP of your EC2 instance
- **ArtifactBucketName**: S3 bucket for artifacts

### Step 7: Push Code to GitHub

```bash
git add .
git commit -m "Initial commit"
git push origin main
```

This will automatically trigger the CI/CD pipeline!

## 📊 Monitoring and Analytics

### Access the Dashboard

1. Open `dashboard/index.html` in a web browser
2. Or deploy it to S3 for web hosting:

```bash
aws s3 cp dashboard/index.html s3://your-bucket/dashboard/
aws s3 website s3://your-bucket --index-document dashboard/index.html
```

### View CloudWatch Metrics

```bash
# View deployment metrics
aws cloudwatch get-metric-statistics \
  --namespace CICD/Deployment \
  --metric-name DeploymentSuccess \
  --start-time $(date -u -d '7 days ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 3600 \
  --statistics Sum
```

### Generate Analytics Report

```bash
python3 scripts/analytics.py --region us-east-1 --output report.json
```

## 🔧 Configuration

### Modify Application Settings

Edit `app/app.js` to customize:
- Port number
- Application features
- Health check behavior

### Adjust Monitoring Frequency

Edit `scripts/health-check.sh`:
```bash
# Change cron schedule (default: every 5 minutes)
*/5 * * * * /opt/cicd-app/health-check.sh
```

### Configure CloudWatch Alarms

Modify `infrastructure/cloudformation-template.yaml`:
```yaml
HealthCheckAlarm:
  Properties:
    EvaluationPeriods: 2  # Number of failures before alarm
    Threshold: 1          # Failure count threshold
```

## 🧪 Testing

### Test the Application Locally

```bash
cd app
npm install
npm start
# Visit http://localhost:3000
```

### Test Deployment Script

```bash
cd scripts
chmod +x deploy.sh
./deploy.sh
```

### Test Health Check

```bash
chmod +x health-check.sh
./health-check.sh http://localhost:3000
```

### Test Rollback

```bash
chmod +x rollback.sh
./rollback.sh
```

### Simulate Failure

Visit `http://your-ec2-ip:3000/fail` to trigger a simulated failure and test automatic rollback.

## 📁 Project Structure

```
cicd-platform/
├── app/
│   ├── app.js              # Main Node.js application
│   ├── package.json        # NPM dependencies
│   └── test.js            # Test suite
├── infrastructure/
│   └── cloudformation-template.yaml  # AWS infrastructure
├── scripts/
│   ├── deploy.sh          # Deployment script
│   ├── health-check.sh    # Health monitoring script
│   ├── rollback.sh        # Rollback automation script
│   └── analytics.py       # Analytics generation
├── dashboard/
│   └── index.html         # Analytics dashboard
├── buildspec.yml          # CodeBuild configuration
└── docs/
    └── README.md          # This file
```

## 🔐 Security Best Practices

1. **IAM Roles**: Use least-privilege IAM roles for all services
2. **Security Groups**: Restrict inbound traffic to necessary ports
3. **Secrets Management**: Store sensitive data in AWS Secrets Manager or Parameter Store
4. **Encryption**: Enable encryption for S3 buckets and EBS volumes
5. **Monitoring**: Enable CloudTrail for audit logging
6. **Access Control**: Use SSH key pairs for EC2 access

## 🐛 Troubleshooting

### Pipeline Fails at Build Stage

Check CodeBuild logs:
```bash
aws codebuild batch-get-builds --ids <build-id>
```

### Application Not Responding

1. SSH into EC2 instance:
```bash
ssh -i cicd-keypair.pem ec2-user@<ec2-public-ip>
```

2. Check application status:
```bash
sudo systemctl status cicd-app
```

3. View application logs:
```bash
sudo journalctl -u cicd-app -n 50
```

### Rollback Not Triggering

Check CloudWatch alarms:
```bash
aws cloudwatch describe-alarms --state-value ALARM
```

## 📈 Performance Optimization

1. **Enable Caching**: Use CloudFront for static content
2. **Auto Scaling**: Add Auto Scaling Group for multiple instances
3. **Load Balancing**: Deploy Application Load Balancer
4. **Database**: Add RDS for persistent data
5. **CDN**: Use CloudFront for global distribution

## 🎓 Learning Objectives

This project demonstrates:

1. **CI/CD Pipeline**: Automated build, test, and deployment
2. **Infrastructure as Code**: CloudFormation for reproducible infrastructure
3. **Monitoring**: CloudWatch metrics and alarms
4. **Automation**: Bash and Python scripting for operations
5. **High Availability**: Rollback mechanisms for reliability
6. **Cloud Services Integration**: Multiple AWS services working together

## 📝 Additional Features to Implement

Ideas for extending this project:

1. **Blue-Green Deployment**: Zero-downtime deployments
2. **Canary Releases**: Gradual rollout to subset of users
3. **A/B Testing**: Compare versions in production
4. **Container Support**: Docker and ECS integration
5. **Multi-Region**: Deploy across multiple AWS regions
6. **Slack Integration**: Deployment notifications to Slack
7. **Advanced Analytics**: Machine learning for failure prediction
8. **Cost Optimization**: Automated resource scaling

## 🤝 Contributing

To contribute to this project:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project is created for educational purposes as part of a Cloud Computing course.

## 📞 Support

For issues or questions:
- Check the troubleshooting section
- Review CloudWatch logs
- Consult AWS documentation
- Contact your instructor

## 🎉 Acknowledgments

- Built for Cloud Computing course project
- Uses AWS best practices and reference architectures
- Inspired by modern DevOps practices

---

**Last Updated**: 2024
**Version**: 1.0.0
**Author**: Cloud Computing Student
