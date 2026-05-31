# Intelligent CI/CD Deployment & Rollback Platform

> A comprehensive cloud-based CI/CD platform with automatic deployment, intelligent failure detection, and automated rollback capabilities.

[![AWS](https://img.shields.io/badge/AWS-Cloud-orange)](https://aws.amazon.com/)
[![Node.js](https://img.shields.io/badge/Node.js-14+-green)](https://nodejs.org/)
[![License](https://img.shields.io/badge/License-Educational-blue)](LICENSE)

## 📋 Project Overview

This project implements a fully automated CI/CD pipeline on AWS that demonstrates:

- ✅ **Automated Deployment Pipeline** - Push code → automatic build → deploy to production
- ✅ **Intelligent Failure Detection** - Real-time health monitoring and failure detection
- ✅ **Automatic Rollback** - Instant rollback to previous stable version on failure
- ✅ **Deployment Analytics** - Comprehensive metrics and deployment history tracking
- ✅ **Build Failure Monitoring** - Automated testing and build validation
- ✅ **Version Tracking** - Complete audit trail of all deployments

## 🏗️ Architecture

```
GitHub → CodePipeline → CodeBuild → S3 → EC2 → CloudWatch
                                            ↓
                                        Rollback ← Alarms
```

**Key AWS Services Used:**
- AWS CodePipeline (CI/CD orchestration)
- AWS CodeBuild (Build automation)
- Amazon EC2 (Application hosting)
- Amazon S3 (Artifact storage)
- Amazon CloudWatch (Monitoring & alerting)
- Amazon SNS (Notifications)

## 🚀 Quick Start

### Prerequisites

- AWS Account with admin access
- AWS CLI configured
- GitHub account
- Git installed

### Deploy in 5 Steps

1. **Clone the repository**
```bash
git clone <your-repo-url>
cd cicd-platform
```

2. **Create GitHub personal access token**
- Go to GitHub Settings → Developer settings → Personal access tokens
- Generate token with `repo` and `admin:repo_hook` permissions

3. **Create EC2 key pair**
```bash
aws ec2 create-key-pair --key-name cicd-keypair \
  --query 'KeyMaterial' --output text > cicd-keypair.pem
chmod 400 cicd-keypair.pem
```

4. **Deploy infrastructure**
```bash
aws cloudformation create-stack \
  --stack-name cicd-platform \
  --template-body file://infrastructure/cloudformation-template.yaml \
  --parameters \
    ParameterKey=GitHubRepo,ParameterValue=YOUR_USERNAME/YOUR_REPO \
    ParameterKey=GitHubBranch,ParameterValue=main \
    ParameterKey=GitHubToken,ParameterValue=YOUR_GITHUB_TOKEN \
    ParameterKey=KeyPairName,ParameterValue=cicd-keypair \
    ParameterKey=NotificationEmail,ParameterValue=your@email.com \
  --capabilities CAPABILITY_IAM
```

5. **Push code to GitHub**
```bash
git push origin main
```

The pipeline will automatically build and deploy your application! 🎉

## 📁 Project Structure

```
cicd-platform/
├── app/                        # Sample Node.js application
│   ├── app.js                 # Main application
│   ├── package.json           # Dependencies
│   └── test.js               # Test suite
├── infrastructure/            # Infrastructure as Code
│   └── cloudformation-template.yaml
├── scripts/                   # Deployment & monitoring scripts
│   ├── deploy.sh             # Deployment automation
│   ├── health-check.sh       # Health monitoring
│   ├── rollback.sh           # Automatic rollback
│   └── analytics.py          # Analytics generation
├── dashboard/                 # Analytics dashboard
│   └── index.html            # Visual dashboard
├── docs/                      # Documentation
│   ├── README.md             # Detailed documentation
│   ├── DEPLOYMENT_GUIDE.md   # Step-by-step deployment
│   └── ARCHITECTURE.md       # Architecture details
└── buildspec.yml             # CodeBuild configuration
```

## ✨ Features

### 1. Automated Deployment Pipeline

- **Continuous Integration**: Automatic builds on every commit
- **Automated Testing**: Run tests before deployment
- **Zero-Touch Deployment**: Fully automated deployment process
- **Version Control**: Track every deployment with version tags

### 2. Intelligent Failure Detection

- **Health Monitoring**: Continuous health checks every 5 minutes
- **Performance Tracking**: Monitor response times and uptime
- **CloudWatch Alarms**: Automatic alerts on failure conditions
- **Multi-level Validation**: Pre and post-deployment checks

### 3. Automatic Rollback System

- **Instant Detection**: Identifies failures immediately
- **Smart Rollback**: Automatically reverts to last stable version
- **Backup Management**: Maintains 5 most recent backups
- **Notification System**: Email alerts for all rollback events

### 4. Deployment Analytics

- **Real-time Dashboard**: Visual analytics of deployments
- **Success Rate Tracking**: Monitor deployment success/failure rates
- **Performance Metrics**: Response times and system health
- **Historical Analysis**: Complete deployment history

### 5. Build Failure Monitoring

- **Automated Testing**: Tests run during build phase
- **Build Validation**: Pre-deployment verification
- **Error Reporting**: Detailed build failure logs
- **CloudWatch Integration**: Build metrics and logs

### 6. Version Tracking

- **Semantic Versioning**: Clear version identification
- **Deployment Metadata**: Complete deployment information
- **Version Comparison**: Track changes between versions
- **Audit Trail**: Complete history of all deployments

## 📊 Monitoring Dashboard

The platform includes a beautiful analytics dashboard that displays:

- ✅ System health status
- 📈 Deployment statistics
- ⚡ Performance metrics
- 🔄 Rollback information
- 📅 Deployment timeline
- 📊 Deployment frequency charts

Access at: `dashboard/index.html`

## 🔧 Configuration

### Customize Application

Edit `app/app.js` to modify application behavior:
```javascript
const PORT = process.env.PORT || 3000;
const VERSION = process.env.APP_VERSION || '1.0.0';
```

### Adjust Monitoring

Modify health check frequency in `scripts/health-check.sh`:
```bash
# Cron schedule (default: every 5 minutes)
*/5 * * * * /opt/cicd-app/health-check.sh
```

### Configure Alarms

Update alarm thresholds in `infrastructure/cloudformation-template.yaml`:
```yaml
HealthCheckAlarm:
  Properties:
    EvaluationPeriods: 2
    Threshold: 1
```

## 🧪 Testing

### Test Locally

```bash
cd app
npm install
npm test
npm start
# Visit http://localhost:3000
```

### Test Deployment

```bash
# Make a change to the application
echo "// Test change" >> app/app.js

# Commit and push
git add .
git commit -m "Test deployment"
git push origin main

# Watch the pipeline in AWS Console
```

### Test Rollback

```bash
# Access your EC2 instance
ssh -i cicd-keypair.pem ec2-user@YOUR_EC2_IP

# Trigger a simulated failure
curl http://localhost:3000/fail

# Watch automatic rollback
sudo tail -f /var/log/cicd-rollback.log
```

## 📚 Documentation

- **[Detailed Documentation](docs/README.md)** - Complete feature documentation
- **[Deployment Guide](docs/DEPLOYMENT_GUIDE.md)** - Step-by-step deployment instructions
- **[Architecture](docs/ARCHITECTURE.md)** - Detailed architecture documentation

## 💰 Cost Estimation

Estimated monthly cost (AWS us-east-1):

| Service | Cost |
|---------|------|
| EC2 t2.micro | ~$8.50 |
| S3 Storage | ~$0.50 |
| CloudWatch | ~$2.00 |
| CodePipeline | Free (1st pipeline) |
| CodeBuild | Free tier |
| Data Transfer | ~$1.00 |
| **Total** | **~$12-15/month** |

## 🛠️ Technologies Used

- **Cloud Platform**: AWS
- **CI/CD**: CodePipeline, CodeBuild
- **Infrastructure**: EC2, S3, CloudWatch, SNS
- **Application**: Node.js, Express
- **IaC**: CloudFormation
- **Scripting**: Bash, Python
- **Version Control**: Git, GitHub
- **Monitoring**: CloudWatch, Custom Metrics

## 🎓 Learning Outcomes

This project demonstrates proficiency in:

1. ✅ Cloud infrastructure design and deployment
2. ✅ CI/CD pipeline implementation
3. ✅ Infrastructure as Code (IaC)
4. ✅ Automated testing and deployment
5. ✅ Monitoring and observability
6. ✅ Disaster recovery and rollback strategies
7. ✅ AWS services integration
8. ✅ DevOps best practices

## 🔒 Security Features

- ✅ IAM roles with least privilege
- ✅ Security groups for network isolation
- ✅ Encrypted S3 buckets
- ✅ Secrets management with Parameter Store
- ✅ CloudWatch logging for audit trails
- ✅ SSH key-based authentication

## 🚀 Advanced Features (Optional Enhancements)

Consider adding these features to make your project stand out:

1. **Blue-Green Deployment** - Zero-downtime deployments
2. **Canary Releases** - Gradual rollout to users
3. **Multi-Region Deployment** - Deploy across multiple AWS regions
4. **Container Support** - Docker and ECS integration
5. **Database Integration** - Add RDS for persistent storage
6. **Load Balancing** - Application Load Balancer for HA
7. **Auto Scaling** - Dynamic scaling based on demand
8. **Advanced Analytics** - Machine learning for failure prediction

## 🐛 Troubleshooting

### Pipeline Not Starting
- Verify GitHub webhook is configured
- Check CodePipeline service role permissions
- Confirm GitHub token is valid

### Deployment Failing
- Check CodeBuild logs in CloudWatch
- Verify EC2 instance has internet access
- Confirm IAM roles have proper permissions

### Application Not Accessible
- Check security group allows port 3000
- Verify EC2 instance is running
- Check application logs: `sudo journalctl -u cicd-app`

See [Deployment Guide](docs/DEPLOYMENT_GUIDE.md) for detailed troubleshooting.

## 📞 Support

For issues or questions:
1. Check the [documentation](docs/)
2. Review CloudWatch logs
3. Consult AWS documentation
4. Contact your instructor

## 🧹 Cleanup

To delete all resources:

```bash
# Empty S3 bucket
aws s3 rm s3://YOUR-BUCKET-NAME --recursive

# Delete CloudFormation stack
aws cloudformation delete-stack --stack-name cicd-platform

# Delete key pair
aws ec2 delete-key-pair --key-name cicd-keypair
rm cicd-keypair.pem
```

## 📄 License

This project is created for educational purposes as part of a Cloud Computing course.

## 🙏 Acknowledgments

- Built for Cloud Computing course project
- Uses AWS best practices and reference architectures
- Inspired by modern DevOps practices

## 👨‍💻 Author

Cloud Computing Student - [Your Name]

---

**Built with ❤️ using AWS Cloud Services**

⭐ Star this repo if you found it helpful!

📝 For detailed documentation, see the [docs](docs/) folder.
