# Deployment Guide

## Quick Start Guide

This guide will help you deploy the Intelligent CI/CD Platform in under 30 minutes.

## Prerequisites Checklist

- [ ] AWS Account with admin access
- [ ] AWS CLI installed and configured
- [ ] GitHub account
- [ ] Git installed locally
- [ ] Text editor

## Step-by-Step Deployment

### 1. Prepare Your AWS Account (5 minutes)

#### 1.1 Configure AWS CLI

```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Default region: us-east-1
# Default output format: json
```

#### 1.2 Verify AWS CLI

```bash
aws sts get-caller-identity
```

You should see your AWS account information.

### 2. Set Up GitHub Repository (5 minutes)

#### 2.1 Create GitHub Repository

1. Go to https://github.com/new
2. Create a new repository named `cicd-platform`
3. Keep it public (or private if you prefer)
4. Do NOT initialize with README

#### 2.2 Generate Personal Access Token

1. Go to GitHub Settings → Developer settings → Personal access tokens → Tokens (classic)
2. Click "Generate new token (classic)"
3. Give it a descriptive name: "CI/CD Platform"
4. Select scopes:
   - [x] `repo` (all)
   - [x] `admin:repo_hook` (all)
5. Generate and **SAVE THE TOKEN** (you won't see it again!)

### 3. Prepare Project Files (3 minutes)

#### 3.1 Clone or Download Project

```bash
# If you have the project files
cd /path/to/cicd-platform

# Initialize Git if not already done
git init
```

#### 3.2 Connect to GitHub

```bash
git remote add origin https://github.com/YOUR_USERNAME/cicd-platform.git
```

### 4. Create EC2 Key Pair (2 minutes)

```bash
# Create key pair
aws ec2 create-key-pair \
  --key-name cicd-keypair \
  --query 'KeyMaterial' \
  --output text > cicd-keypair.pem

# Set proper permissions
chmod 400 cicd-keypair.pem

# Verify
ls -l cicd-keypair.pem
```

### 5. Deploy Infrastructure (10 minutes)

#### 5.1 Review CloudFormation Parameters

You'll need:
- GitHub repository (format: `username/repo`)
- GitHub branch (usually `main`)
- GitHub token (from step 2.2)
- EC2 key pair name (from step 4)
- Your email address for notifications

#### 5.2 Deploy Stack

```bash
aws cloudformation create-stack \
  --stack-name cicd-platform \
  --template-body file://infrastructure/cloudformation-template.yaml \
  --parameters \
    ParameterKey=GitHubRepo,ParameterValue=YOUR_USERNAME/cicd-platform \
    ParameterKey=GitHubBranch,ParameterValue=main \
    ParameterKey=GitHubToken,ParameterValue=YOUR_GITHUB_TOKEN \
    ParameterKey=KeyPairName,ParameterValue=cicd-keypair \
    ParameterKey=NotificationEmail,ParameterValue=your-email@example.com \
  --capabilities CAPABILITY_IAM \
  --region us-east-1
```

#### 5.3 Monitor Stack Creation

```bash
# Watch the stack creation progress
aws cloudformation wait stack-create-complete \
  --stack-name cicd-platform \
  --region us-east-1

# Or check status manually
aws cloudformation describe-stacks \
  --stack-name cicd-platform \
  --region us-east-1 \
  --query 'Stacks[0].StackStatus'
```

This takes about 10-15 minutes. Status will change from:
- `CREATE_IN_PROGRESS` → `CREATE_COMPLETE`

If it fails, check:
```bash
aws cloudformation describe-stack-events \
  --stack-name cicd-platform \
  --region us-east-1 \
  --max-items 10
```

### 6. Get Infrastructure Details (1 minute)

```bash
# Get all stack outputs
aws cloudformation describe-stacks \
  --stack-name cicd-platform \
  --region us-east-1 \
  --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
  --output table
```

Save these values:
- **ApplicationURL**: `http://X.X.X.X:3000`
- **EC2PublicIP**: `X.X.X.X`
- **ArtifactBucketName**: `cicd-artifacts-XXXX`
- **PipelineName**: `CICD-Pipeline`

### 7. Push Code to Trigger Pipeline (2 minutes)

```bash
# Make sure you're in the project root
cd /path/to/cicd-platform

# Add all files
git add .

# Commit
git commit -m "Initial deployment - CI/CD Platform"

# Push to GitHub
git push -u origin main
```

### 8. Verify Deployment (5 minutes)

#### 8.1 Check Pipeline Status

```bash
aws codepipeline get-pipeline-state \
  --name CICD-Pipeline \
  --region us-east-1
```

Or visit AWS Console → CodePipeline → CICD-Pipeline

#### 8.2 Wait for Pipeline to Complete

Pipeline stages:
1. **Source** (30 seconds) - Pulls from GitHub
2. **Build** (2-3 minutes) - Builds and tests
3. **Deploy** (1-2 minutes) - Deploys to EC2

Total time: ~5 minutes

#### 8.3 Confirm Email Subscription

Check your email for AWS SNS confirmation and click the confirmation link.

#### 8.4 Access Application

Once pipeline completes:

```bash
# Get the application URL
echo "http://$(aws cloudformation describe-stacks \
  --stack-name cicd-platform \
  --query 'Stacks[0].Outputs[?OutputKey==`EC2PublicIP`].OutputValue' \
  --output text):3000"
```

Open this URL in your browser. You should see the CI/CD Platform demo application!

## Post-Deployment Verification

### Test Health Endpoint

```bash
curl http://YOUR_EC2_IP:3000/health
```

Expected response:
```json
{
  "status": "healthy",
  "version": "xxxxx-20240101-120000",
  "hostname": "ip-10-0-1-xxx",
  "uptime": 123.45,
  "timestamp": "2024-01-01T12:00:00.000Z"
}
```

### SSH into EC2 Instance

```bash
ssh -i cicd-keypair.pem ec2-user@YOUR_EC2_IP
```

Check application:
```bash
# Check service status
sudo systemctl status cicd-app

# View logs
sudo journalctl -u cicd-app -n 50

# Check deployment log
sudo tail -f /var/log/cicd-deployment.log
```

### View CloudWatch Metrics

```bash
# List available metrics
aws cloudwatch list-metrics \
  --namespace CICD/Deployment \
  --region us-east-1

# Get deployment success count
aws cloudwatch get-metric-statistics \
  --namespace CICD/Deployment \
  --metric-name DeploymentSuccess \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum \
  --region us-east-1
```

## Testing the Platform

### Test Automatic Deployment

1. Make a change to `app/app.js`:
```javascript
// Change the title
<h1>🚀 Intelligent CI/CD Platform - UPDATED!</h1>
```

2. Commit and push:
```bash
git add app/app.js
git commit -m "Update application title"
git push origin main
```

3. Watch the pipeline execute automatically!

### Test Rollback (Advanced)

1. SSH into EC2:
```bash
ssh -i cicd-keypair.pem ec2-user@YOUR_EC2_IP
```

2. Trigger a failure:
```bash
curl http://localhost:3000/fail
```

3. Watch the rollback:
```bash
sudo tail -f /var/log/cicd-rollback.log
```

## Troubleshooting

### Pipeline Stuck in Progress

```bash
# Check CodeBuild logs
aws codebuild batch-get-builds \
  --ids $(aws codepipeline get-pipeline-state \
    --name CICD-Pipeline \
    --query 'stageStates[1].actionStates[0].latestExecution.externalExecutionId' \
    --output text)
```

### Application Not Responding

```bash
# Check EC2 instance status
aws ec2 describe-instance-status \
  --instance-ids $(aws cloudformation describe-stacks \
    --stack-name cicd-platform \
    --query 'Stacks[0].Outputs[?OutputKey==`EC2InstanceId`].OutputValue' \
    --output text)

# Check security group
aws ec2 describe-security-groups \
  --filters Name=group-name,Values=CICD-SG
```

### CloudFormation Stack Failed

```bash
# Get error details
aws cloudformation describe-stack-events \
  --stack-name cicd-platform \
  --query 'StackEvents[?ResourceStatus==`CREATE_FAILED`]'

# Delete failed stack
aws cloudformation delete-stack --stack-name cicd-platform
```

## Clean Up (When Done)

### Delete Everything

```bash
# Empty S3 bucket first
aws s3 rm s3://$(aws cloudformation describe-stacks \
  --stack-name cicd-platform \
  --query 'Stacks[0].Outputs[?OutputKey==`ArtifactBucketName`].OutputValue' \
  --output text) --recursive

# Delete CloudFormation stack
aws cloudformation delete-stack \
  --stack-name cicd-platform

# Wait for deletion
aws cloudformation wait stack-delete-complete \
  --stack-name cicd-platform

# Delete key pair
aws ec2 delete-key-pair --key-name cicd-keypair
rm cicd-keypair.pem
```

## Cost Estimation

With this setup, expected monthly costs (us-east-1):

- EC2 t2.micro: ~$8.50/month
- S3 storage: ~$0.50/month (for artifacts)
- CloudWatch: ~$2/month (custom metrics + logs)
- CodePipeline: Free (1 pipeline/month)
- CodeBuild: Free tier covers typical usage
- Data transfer: ~$1/month

**Total estimated cost: ~$12-15/month**

## Next Steps

1. ✅ Deploy infrastructure
2. ✅ Verify application is running
3. ✅ Test automatic deployment
4. 📊 View analytics dashboard
5. 🔍 Review CloudWatch metrics
6. 🎯 Test rollback functionality
7. 📝 Document your customizations
8. 🎓 Present to your class!

## Support Resources

- AWS CloudFormation Documentation
- AWS CodePipeline User Guide
- AWS CloudWatch Documentation
- GitHub Actions Documentation
- Node.js Documentation

---

**Congratulations!** You now have a fully functional CI/CD platform with automatic deployment and rollback capabilities! 🎉
