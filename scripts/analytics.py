#!/usr/bin/env python3
"""
CloudWatch Metrics Analytics Script
Fetches and analyzes deployment metrics from CloudWatch
"""

import boto3
import json
from datetime import datetime, timedelta
from collections import defaultdict

class CICDAnalytics:
    def __init__(self, region='us-east-1'):
        self.cloudwatch = boto3.client('cloudwatch', region_name=region)
        self.s3 = boto3.client('s3', region_name=region)
        
    def get_metric_statistics(self, namespace, metric_name, start_time, end_time, 
                             period=300, statistic='Sum', dimensions=None):
        """Fetch metric statistics from CloudWatch"""
        params = {
            'Namespace': namespace,
            'MetricName': metric_name,
            'StartTime': start_time,
            'EndTime': end_time,
            'Period': period,
            'Statistics': [statistic]
        }
        
        if dimensions:
            params['Dimensions'] = dimensions
            
        response = self.cloudwatch.get_metric_statistics(**params)
        return sorted(response['Datapoints'], key=lambda x: x['Timestamp'])
    
    def get_deployment_stats(self, days=30):
        """Get deployment statistics for the specified number of days"""
        end_time = datetime.utcnow()
        start_time = end_time - timedelta(days=days)
        
        # Get successful deployments
        success_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='DeploymentSuccess',
            start_time=start_time,
            end_time=end_time
        )
        
        # Get failed deployments
        failure_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='DeploymentFailure',
            start_time=start_time,
            end_time=end_time
        )
        
        # Get rollbacks
        rollback_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='RollbackSuccess',
            start_time=start_time,
            end_time=end_time
        )
        
        total_success = sum(d['Sum'] for d in success_data)
        total_failure = sum(d['Sum'] for d in failure_data)
        total_rollbacks = sum(d['Sum'] for d in rollback_data)
        total_deployments = total_success + total_failure
        
        success_rate = (total_success / total_deployments * 100) if total_deployments > 0 else 0
        
        return {
            'total_deployments': int(total_deployments),
            'successful_deployments': int(total_success),
            'failed_deployments': int(total_failure),
            'total_rollbacks': int(total_rollbacks),
            'success_rate': round(success_rate, 2),
            'period_days': days
        }
    
    def get_health_metrics(self, hours=24):
        """Get application health metrics"""
        end_time = datetime.utcnow()
        start_time = end_time - timedelta(hours=hours)
        
        # Get health check success/failure
        health_success = self.get_metric_statistics(
            namespace='CICD/Application',
            metric_name='HealthCheckSuccess',
            start_time=start_time,
            end_time=end_time
        )
        
        health_failure = self.get_metric_statistics(
            namespace='CICD/Application',
            metric_name='HealthCheckFailed',
            start_time=start_time,
            end_time=end_time
        )
        
        # Get response time
        response_time = self.get_metric_statistics(
            namespace='CICD/Application',
            metric_name='ResponseTime',
            start_time=start_time,
            end_time=end_time,
            statistic='Average'
        )
        
        total_checks = len(health_success) + len(health_failure)
        uptime = (len(health_success) / total_checks * 100) if total_checks > 0 else 0
        
        avg_response_time = (
            sum(d['Average'] for d in response_time) / len(response_time)
            if response_time else 0
        )
        
        return {
            'uptime_percentage': round(uptime, 2),
            'total_health_checks': total_checks,
            'successful_checks': len(health_success),
            'failed_checks': len(health_failure),
            'average_response_time_ms': round(avg_response_time, 2),
            'period_hours': hours
        }
    
    def get_deployment_timeline(self, days=7):
        """Get deployment timeline for visualization"""
        end_time = datetime.utcnow()
        start_time = end_time - timedelta(days=days)
        
        # Get all deployment events
        success_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='DeploymentSuccess',
            start_time=start_time,
            end_time=end_time,
            period=3600  # 1 hour periods
        )
        
        failure_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='DeploymentFailure',
            start_time=start_time,
            end_time=end_time,
            period=3600
        )
        
        rollback_data = self.get_metric_statistics(
            namespace='CICD/Deployment',
            metric_name='RollbackSuccess',
            start_time=start_time,
            end_time=end_time,
            period=3600
        )
        
        # Organize by day
        daily_stats = defaultdict(lambda: {'success': 0, 'failure': 0, 'rollback': 0})
        
        for point in success_data:
            day = point['Timestamp'].strftime('%Y-%m-%d')
            daily_stats[day]['success'] += point['Sum']
            
        for point in failure_data:
            day = point['Timestamp'].strftime('%Y-%m-%d')
            daily_stats[day]['failure'] += point['Sum']
            
        for point in rollback_data:
            day = point['Timestamp'].strftime('%Y-%m-%d')
            daily_stats[day]['rollback'] += point['Sum']
        
        return dict(daily_stats)
    
    def get_system_metrics(self, hours=24):
        """Get system-level metrics (CPU, Memory, Disk)"""
        end_time = datetime.utcnow()
        start_time = end_time - timedelta(hours=hours)
        
        metrics = {}
        
        # CPU Usage
        cpu_data = self.get_metric_statistics(
            namespace='CICD/System',
            metric_name='CPU_IDLE',
            start_time=start_time,
            end_time=end_time,
            statistic='Average'
        )
        
        if cpu_data:
            avg_cpu_idle = sum(d['Average'] for d in cpu_data) / len(cpu_data)
            metrics['avg_cpu_usage'] = round(100 - avg_cpu_idle, 2)
        
        # Memory Usage
        mem_data = self.get_metric_statistics(
            namespace='CICD/System',
            metric_name='MEM_USED',
            start_time=start_time,
            end_time=end_time,
            statistic='Average'
        )
        
        if mem_data:
            metrics['avg_memory_usage'] = round(
                sum(d['Average'] for d in mem_data) / len(mem_data), 2
            )
        
        # Disk Usage
        disk_data = self.get_metric_statistics(
            namespace='CICD/System',
            metric_name='DISK_USED',
            start_time=start_time,
            end_time=end_time,
            statistic='Average'
        )
        
        if disk_data:
            metrics['avg_disk_usage'] = round(
                sum(d['Average'] for d in disk_data) / len(disk_data), 2
            )
        
        return metrics
    
    def generate_report(self, output_file='analytics-report.json'):
        """Generate comprehensive analytics report"""
        print("Generating CI/CD Analytics Report...")
        
        report = {
            'generated_at': datetime.utcnow().isoformat(),
            'deployment_stats_30d': self.get_deployment_stats(days=30),
            'deployment_stats_7d': self.get_deployment_stats(days=7),
            'health_metrics_24h': self.get_health_metrics(hours=24),
            'system_metrics_24h': self.get_system_metrics(hours=24),
            'deployment_timeline_7d': self.get_deployment_timeline(days=7)
        }
        
        # Save to file
        with open(output_file, 'w') as f:
            json.dump(report, f, indent=2)
        
        print(f"Report saved to {output_file}")
        
        # Print summary
        print("\n" + "="*50)
        print("CI/CD ANALYTICS SUMMARY")
        print("="*50)
        
        stats = report['deployment_stats_30d']
        print(f"\nDeployment Stats (Last 30 Days):")
        print(f"  Total Deployments: {stats['total_deployments']}")
        print(f"  Successful: {stats['successful_deployments']}")
        print(f"  Failed: {stats['failed_deployments']}")
        print(f"  Rollbacks: {stats['total_rollbacks']}")
        print(f"  Success Rate: {stats['success_rate']}%")
        
        health = report['health_metrics_24h']
        print(f"\nHealth Metrics (Last 24 Hours):")
        print(f"  Uptime: {health['uptime_percentage']}%")
        print(f"  Total Health Checks: {health['total_health_checks']}")
        print(f"  Avg Response Time: {health['average_response_time_ms']}ms")
        
        system = report['system_metrics_24h']
        if system:
            print(f"\nSystem Metrics (Last 24 Hours):")
            if 'avg_cpu_usage' in system:
                print(f"  Avg CPU Usage: {system['avg_cpu_usage']}%")
            if 'avg_memory_usage' in system:
                print(f"  Avg Memory Usage: {system['avg_memory_usage']}%")
            if 'avg_disk_usage' in system:
                print(f"  Avg Disk Usage: {system['avg_disk_usage']}%")
        
        print("\n" + "="*50)
        
        return report


def main():
    """Main function"""
    import argparse
    
    parser = argparse.ArgumentParser(description='CI/CD Analytics Tool')
    parser.add_argument('--region', default='us-east-1', help='AWS region')
    parser.add_argument('--output', default='analytics-report.json', help='Output file')
    parser.add_argument('--days', type=int, default=30, help='Days of deployment stats')
    
    args = parser.parse_args()
    
    analytics = CICDAnalytics(region=args.region)
    analytics.generate_report(output_file=args.output)


if __name__ == '__main__':
    main()
