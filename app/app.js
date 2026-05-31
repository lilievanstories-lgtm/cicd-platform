const express = require('express');
const os = require('os');
const app = express();
const PORT = process.env.PORT || 3000;

// Metadata for version tracking
const VERSION = process.env.APP_VERSION || '1.0.0';
const DEPLOYMENT_TIME = new Date().toISOString();
const HOSTNAME = os.hostname();

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    version: VERSION,
    hostname: HOSTNAME,
    uptime: process.uptime(),
    timestamp: new Date().toISOString()
  });
});

// Version endpoint for tracking
app.get('/version', (req, res) => {
  res.json({
    version: VERSION,
    deploymentTime: DEPLOYMENT_TIME,
    hostname: HOSTNAME,
    nodeVersion: process.version
  });
});

// Main application endpoint
app.get('/', (req, res) => {
  res.send(`
    <!DOCTYPE html>
    <html>
    <head>
      <title>CI/CD Platform Demo</title>
      <style>
        body {
          font-family: Arial, sans-serif;
          max-width: 800px;
          margin: 50px auto;
          padding: 20px;
          background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
          color: white;
        }
        .container {
          background: rgba(255, 255, 255, 0.1);
          padding: 30px;
          border-radius: 10px;
          backdrop-filter: blur(10px);
        }
        h1 { margin-top: 0; }
        .info { 
          background: rgba(255, 255, 255, 0.2);
          padding: 15px;
          border-radius: 5px;
          margin: 10px 0;
        }
        .label { font-weight: bold; }
      </style>
    </head>
    <body>
      <div class="container">
        <h1>🚀 Intelligent CI/CD Platform</h1>
        <p>This is a demo application deployed through an automated CI/CD pipeline with intelligent rollback capabilities.</p>
        
        <div class="info">
          <div><span class="label">Version:</span> ${VERSION}</div>
          <div><span class="label">Hostname:</span> ${HOSTNAME}</div>
          <div><span class="label">Deployed:</span> ${DEPLOYMENT_TIME}</div>
          <div><span class="label">Uptime:</span> ${Math.floor(process.uptime())}s</div>
        </div>

        <h2>Features</h2>
        <ul>
          <li>Automated deployment via AWS CodePipeline</li>
          <li>Real-time health monitoring with CloudWatch</li>
          <li>Intelligent failure detection</li>
          <li>Automatic rollback on failure</li>
          <li>Deployment analytics and version tracking</li>
        </ul>
      </div>
    </body>
    </html>
  `);
});

// Metrics endpoint for CloudWatch
app.get('/metrics', (req, res) => {
  res.json({
    version: VERSION,
    uptime: process.uptime(),
    memory: process.memoryUsage(),
    cpu: process.cpuUsage(),
    timestamp: new Date().toISOString()
  });
});

// Simulate failure endpoint (for testing rollback)
app.get('/fail', (req, res) => {
  console.error('Simulated failure triggered');
  process.exit(1);
});

app.listen(PORT, () => {
  console.log(`Application v${VERSION} running on port ${PORT}`);
  console.log(`Hostname: ${HOSTNAME}`);
  console.log(`Deployment time: ${DEPLOYMENT_TIME}`);
});
