# Quick Start Checklist

## Pre-Deployment Checklist

### 1. Prerequisites (30 minutes)

- [ ] AWS Account created
- [ ] AWS CLI installed
- [ ] AWS CLI configured (`aws configure`)
- [ ] Git installed
- [ ] GitHub account created
- [ ] Node.js installed (optional, for local testing)
- [ ] Text editor/IDE ready

**Verify Prerequisites:**
```bash
./setup-check.sh
```

### 2. GitHub Setup (10 minutes)

- [ ] Create new GitHub repository named `cicd-platform`
- [ ] Keep repository public (or private)
- [ ] Do NOT initialize with README
- [ ] Generate Personal Access Token:
  - Go to: Settings → Developer settings → Personal access tokens
  - Scopes: `repo` and `admin:repo_hook`
  - **Save token securely!**

### 3. AWS Preparation (5 minutes)

- [ ] Create EC2 Key Pair:
```bash
aws ec2 create-key-pair \
  --key-name cicd-keypair \
  --query 'KeyMaterial' \
  --output text > cicd-keypair.pem
chmod 400 cicd-keypair.pem
```

- [ ] Note your email address for notifications
- [ ] Verify AWS region is set (default: us-east-1)

### 4. Project Setup (5 minutes)

- [ ] Download/clone project files
- [ ] Navigate to project directory
- [ ] Initialize Git (if not already done):
```bash
git init
git remote add origin https://github.com/YOUR_USERNAME/cicd-platform.git
```

### 5. Infrastructure Deployment (15 minutes)

- [ ] Review CloudFormation parameters
- [ ] Deploy stack:
```bash
aws cloudformation create-stack \
  --stack-name cicd-platform \
  --template-body file://infrastructure/cloudformation-template.yaml \
  --parameters \
    ParameterKey=GitHubRepo,ParameterValue=YOUR_USERNAME/cicd-platform \
    ParameterKey=GitHubBranch,ParameterValue=main \
    ParameterKey=GitHubToken,ParameterValue=YOUR_GITHUB_TOKEN \
    ParameterKey=KeyPairName,ParameterValue=cicd-keypair \
    ParameterKey=NotificationEmail,ParameterValue=your@email.com \
  --capabilities CAPABILITY_IAM
```

- [ ] Monitor stack creation:
```bash
aws cloudformation wait stack-create-complete --stack-name cicd-platform
```

- [ ] Get stack outputs:
```bash
aws cloudformation describe-stacks \
  --stack-name cicd-platform \
  --query 'Stacks[0].Outputs'
```

**Save these values:**
- ApplicationURL: ________________
- EC2PublicIP: ________________
- ArtifactBucketName: ________________

### 6. Code Deployment (5 minutes)

- [ ] Commit all files:
```bash
git add .
git commit -m "Initial deployment - CI/CD Platform"
```

- [ ] Push to GitHub:
```bash
git push -u origin main
```

- [ ] Verify pipeline started in AWS Console

### 7. Verification (10 minutes)

- [ ] Confirm email subscription (check inbox)
- [ ] Wait for pipeline to complete (~5 minutes)
- [ ] Check pipeline status:
```bash
aws codepipeline get-pipeline-state --name CICD-Pipeline
```

- [ ] Test application:
```bash
curl http://YOUR_EC2_IP:3000/health
```

- [ ] Open application in browser:
```
http://YOUR_EC2_IP:3000
```

- [ ] SSH into EC2 (optional):
```bash
ssh -i cicd-keypair.pem ec2-user@YOUR_EC2_IP
```

## Post-Deployment Testing

### Test Automatic Deployment

- [ ] Make a code change:
```bash
# Edit app/app.js - change the title
git add app/app.js
git commit -m "Update application title"
git push origin main
```

- [ ] Watch pipeline execute automatically
- [ ] Verify updated application

### Test Rollback (Advanced)

- [ ] SSH into EC2
- [ ] Trigger simulated failure:
```bash
curl http://localhost:3000/fail
```
- [ ] Watch automatic rollback
- [ ] Verify application restored

### View Analytics

- [ ] Open dashboard:
```
Open: dashboard/index.html
```

- [ ] Generate analytics report:
```bash
python3 scripts/analytics.py --region us-east-1
```

- [ ] View CloudWatch metrics in AWS Console

## Common Issues & Solutions

### Issue: Pipeline not starting
**Solution:**
- Check GitHub webhook configuration
- Verify GitHub token permissions
- Check CodePipeline service role

### Issue: Build failing
**Solution:**
- Check CodeBuild logs in CloudWatch
- Verify buildspec.yml syntax
- Check npm dependencies

### Issue: Deployment failing
**Solution:**
- SSH into EC2: `ssh -i cicd-keypair.pem ec2-user@YOUR_EC2_IP`
- Check logs: `sudo journalctl -u cicd-app -n 50`
- Verify IAM role permissions

### Issue: Application not accessible
**Solution:**
- Check security group allows port 3000
- Verify EC2 instance is running
- Check application status: `sudo systemctl status cicd-app`

## Success Criteria

✅ **You're successful when:**
- [ ] Pipeline automatically deploys on git push
- [ ] Application is accessible via browser
- [ ] Health check endpoint returns 200
- [ ] CloudWatch metrics are being collected
- [ ] Email notifications are received
- [ ] Dashboard displays deployment stats

## Documentation Reference

- **Full Documentation**: `docs/README.md`
- **Deployment Guide**: `docs/DEPLOYMENT_GUIDE.md`
- **Architecture**: `docs/ARCHITECTURE.md`
- **Presentation**: `docs/PRESENTATION.md`

## Cleanup (When Done)

- [ ] Empty S3 bucket:
```bash
aws s3 rm s3://YOUR_BUCKET_NAME --recursive
```

- [ ] Delete CloudFormation stack:
```bash
aws cloudformation delete-stack --stack-name cicd-platform
```

- [ ] Wait for deletion:
```bash
aws cloudformation wait stack-delete-complete --stack-name cicd-platform
```

- [ ] Delete key pair:
```bash
aws ec2 delete-key-pair --key-name cicd-keypair
rm cicd-keypair.pem
```

## Estimated Total Time

- Prerequisites: 30 minutes
- Setup: 20 minutes
- Deployment: 15 minutes
- Testing: 15 minutes
- **Total: ~80 minutes (1 hour 20 minutes)**

## Tips for Success

1. ✅ Run `./setup-check.sh` first
2. ✅ Keep GitHub token secure
3. ✅ Save all AWS outputs
4. ✅ Monitor CloudFormation events
5. ✅ Check email for SNS confirmation
6. ✅ Test locally before deploying
7. ✅ Read error messages carefully
8. ✅ Use AWS Console for troubleshooting
9. ✅ Document your changes
10. ✅ Have fun learning!

---

**Good Luck! 🚀**

For detailed help, see the documentation in the `docs/` folder.
