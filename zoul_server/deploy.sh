#!/bin/bash
# ============================================
# Zoul Market Server - VPS Deployment Script
# VPS: 89.167.122.108 (Ubuntu 24.04)
# ============================================

set -e

echo "🚀 Zoul Market Server - Deployment Starting..."
echo "================================================"

# 1. Update system
echo "📦 Updating system packages..."
apt update && apt upgrade -y

# 2. Install Node.js 20
echo "📦 Installing Node.js 20..."
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
    apt install -y nodejs
fi
echo "✅ Node.js $(node -v) installed"
echo "✅ npm $(npm -v) installed"

# 3. Install MongoDB 7
echo "📦 Installing MongoDB 7..."
if ! command -v mongod &> /dev/null; then
    apt install -y gnupg curl
    curl -fsSL https://www.mongodb.org/static/pgp/server-7.0.asc | gpg --dearmor -o /usr/share/keyrings/mongodb-server-7.0.gpg
    echo "deb [ signed-by=/usr/share/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/ubuntu jammy/mongodb-org/7.0 multiverse" | tee /etc/apt/sources.list.d/mongodb-org-7.0.list
    apt update
    apt install -y mongodb-org
    systemctl start mongod
    systemctl enable mongod
fi
echo "✅ MongoDB installed and running"

# 4. Install PM2
echo "📦 Installing PM2..."
npm install -g pm2

# 5. Create app directories
echo "📁 Setting up app directories..."
mkdir -p /opt/zoul_server
mkdir -p /opt/zoul_server/uploads
mkdir -p /opt/zoul_admin

# 6. Copy project files (assumes files already on server via scp)
echo "📁 Project files should be in /opt/zoul_server and /opt/zoul_admin"

# 7. Install dependencies
cd /opt/zoul_server
if [ -f "package.json" ]; then
    echo "📦 Installing Node.js dependencies..."
    npm install --production
    echo "✅ Dependencies installed"
fi

# 8. Setup production .env
if [ ! -f ".env" ]; then
    echo "⚙️ Creating production .env..."
    JWT_KEY=$(openssl rand -hex 16)
    cat > .env << EOF
# Zoul Market Production Environment
PORT=3000
MONGODB_URI=mongodb://localhost:27017/zoul_market
JWT_SECRET=zoul_market_production_${JWT_KEY}
JWT_EXPIRES_IN=30d

# Telegram Bot
TELEGRAM_BOT_TOKEN=YOUR_TELEGRAM_BOT_TOKEN

# Upload
MAX_FILE_SIZE=5242880
UPLOAD_DIR=./uploads

# Server URL (for image URLs)
SERVER_URL=http://89.167.122.108:3000
EOF
    echo "✅ .env created"
fi

# 9. Open firewall port
echo "🔥 Configuring firewall..."
ufw allow 3000/tcp
ufw allow 22/tcp
ufw --force enable
echo "✅ Firewall configured (ports 22, 3000 open)"

# 10. Start with PM2
echo "🚀 Starting server with PM2..."
cd /opt/zoul_server
pm2 stop zoul-server 2>/dev/null || true
pm2 start server.js --name zoul-server
pm2 save
pm2 startup

echo ""
echo "============================================"
echo "✅ Deployment Complete!"
echo "============================================"
echo "📡 API:    http://89.167.122.108:3000/api"
echo "🏥 Health: http://89.167.122.108:3000/api/health"
echo "🖥️  Admin:  http://89.167.122.108:3000/admin"
echo "📁 Uploads: http://89.167.122.108:3000/uploads"
echo ""
echo "📋 Useful PM2 Commands:"
echo "   pm2 logs zoul-server    # View logs"
echo "   pm2 restart zoul-server # Restart server"
echo "   pm2 status              # Check status"
echo "============================================"
