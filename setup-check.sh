#!/bin/bash
# Setup and Prerequisites Validation Script
# Run this before deploying the CI/CD platform

set -e

echo "========================================="
echo "CI/CD Platform Setup Validator"
echo "========================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Track overall status
ALL_GOOD=true

check_command() {
    local cmd=$1
    local name=$2
    
    if command -v $cmd &> /dev/null; then
        echo -e "${GREEN}✓${NC} $name is installed"
        return 0
    else
        echo -e "${RED}✗${NC} $name is NOT installed"
        ALL_GOOD=false
        return 1
    fi
}

check_aws_config() {
    if aws sts get-caller-identity &> /dev/null; then
        echo -e "${GREEN}✓${NC} AWS CLI is configured"
        AWS_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
        AWS_REGION=$(aws configure get region)
        echo "  Account: $AWS_ACCOUNT"
        echo "  Region: $AWS_REGION"
        return 0
    else
        echo -e "${RED}✗${NC} AWS CLI is NOT configured"
        echo "  Run: aws configure"
        ALL_GOOD=false
        return 1
    fi
}

check_git_config() {
    if git config --get user.name &> /dev/null && git config --get user.email &> /dev/null; then
        echo -e "${GREEN}✓${NC} Git is configured"
        echo "  User: $(git config --get user.name)"
        echo "  Email: $(git config --get user.email)"
        return 0
    else
        echo -e "${RED}✗${NC} Git is NOT configured"
        echo "  Run: git config --global user.name 'Your Name'"
        echo "  Run: git config --global user.email 'your@email.com'"
        ALL_GOOD=false
        return 1
    fi
}

echo "Checking Prerequisites..."
echo ""

# Check required commands
echo "1. Checking Required Tools:"
check_command "aws" "AWS CLI"
check_command "git" "Git"
check_command "node" "Node.js" || echo "  Optional for local testing"
check_command "npm" "NPM" || echo "  Optional for local testing"
check_command "python3" "Python 3" || echo "  Optional for analytics"
check_command "jq" "jq (JSON processor)" || echo "  Optional but recommended"
echo ""

# Check AWS configuration
echo "2. Checking AWS Configuration:"
check_aws_config
echo ""

# Check Git configuration
echo "3. Checking Git Configuration:"
check_git_config
echo ""

# Check AWS permissions
echo "4. Checking AWS Permissions:"
if aws cloudformation describe-stacks --stack-name test-permissions-check 2>&1 | grep -q "does not exist\|User.*is not authorized"; then
    echo -e "${GREEN}✓${NC} AWS permissions appear sufficient"
else
    echo -e "${YELLOW}⚠${NC}  Unable to verify all AWS permissions"
    echo "  Make sure you have permissions for:"
    echo "  - CloudFormation"
    echo "  - EC2"
    echo "  - S3"
    echo "  - CodePipeline"
    echo "  - CodeBuild"
    echo "  - CloudWatch"
    echo "  - SNS"
    echo "  - IAM (for creating roles)"
fi
echo ""

# Summary
echo "========================================="
if [ "$ALL_GOOD" = true ]; then
    echo -e "${GREEN}✓ All prerequisites are met!${NC}"
    echo ""
    echo "You're ready to deploy! Next steps:"
    echo ""
    echo "1. Create GitHub personal access token:"
    echo "   https://github.com/settings/tokens"
    echo ""
    echo "2. Create EC2 key pair:"
    echo "   aws ec2 create-key-pair --key-name cicd-keypair --query 'KeyMaterial' --output text > cicd-keypair.pem"
    echo "   chmod 400 cicd-keypair.pem"
    echo ""
    echo "3. Deploy infrastructure:"
    echo "   See docs/DEPLOYMENT_GUIDE.md for detailed instructions"
    echo ""
else
    echo -e "${RED}✗ Some prerequisites are missing${NC}"
    echo ""
    echo "Please install missing tools and configure AWS CLI before proceeding."
    echo ""
    echo "Quick Install Guide:"
    echo "  - AWS CLI: https://aws.amazon.com/cli/"
    echo "  - Git: https://git-scm.com/downloads"
    echo "  - Node.js: https://nodejs.org/"
    echo ""
fi
echo "========================================="

# Exit with appropriate code
if [ "$ALL_GOOD" = true ]; then
    exit 0
else
    exit 1
fi
