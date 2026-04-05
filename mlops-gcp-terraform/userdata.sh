#!/bin/bash

set -e

# ── Logging setup ─────────────────────────────────────────────
exec > >(tee /var/log/userdata.log | logger -t userdata -s 2>/dev/console) 2>&1
echo "=========================================="
echo " MLOps Intent Classifier - Setup Started"
echo " $(date)"
echo "=========================================="

# ── Variables ─────────────────────────────────────────────────
export APP_DIR=/opt/intent-app
export REPO_URL=https://github.com/Vinays4/Intent-classifier-model.git

# ── System update & dependencies ──────────────────────────────
echo "[1/8] Updating system packages..."
apt update -y
apt install -y \
    git \
    python3 \
    python3-venv \
    python3-pip \
    nginx \
    curl

# ── App directory ─────────────────────────────────────────────
echo "[2/8] Setting up app directory..."
mkdir -p $APP_DIR
cd $APP_DIR

# ── Clone repository ──────────────────────────────────────────
echo "[3/8] Cloning repository..."
# HTTPS clone — no SSH keys needed on a fresh VM
git clone $REPO_URL .

# ── Python virtual environment ────────────────────────────────
echo "[4/8] Creating Python virtual environment..."
python3 -m venv .venv
source .venv/bin/activate

pip install --upgrade pip
pip install -r requirements.txt

# ── Train the model ───────────────────────────────────────────
echo "[5/8] Training the model..."
python3 model/train.py

# ── Systemd service for Gunicorn ──────────────────────────────
echo "[6/8] Creating Gunicorn systemd service..."
cat > /etc/systemd/system/intent_gunicorn.service <<'EOF'
[Unit]
Description=Gunicorn instance for intent classifier.
After=network.target

[Service]
User=root
Group=root
WorkingDirectory=/opt/intent-app
Environment="PATH=/opt/intent-app/.venv/bin"
ExecStart=/opt/intent-app/.venv/bin/gunicorn --workers 3 --bind 127.0.0.1:6000 wsgi:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# ── Nginx reverse proxy ───────────────────────────────────────
echo "[7/8] Configuring Nginx..."

# Remove default site — prevents conflicting server_name warning
rm -f /etc/nginx/sites-enabled/default

cat > /etc/nginx/conf.d/intent_app.conf <<'EOF'
server {
    listen 80;
    server_name _;

    location /predict {
        proxy_pass http://127.0.0.1:6000/predict;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_connect_timeout 60s;
        proxy_read_timeout 120s;
    }

    location /health {
        proxy_pass http://127.0.0.1:6000/health;
        proxy_set_header Host $host;
    }
}
EOF

# Validate nginx config
nginx -t

# ── Enable & start services ───────────────────────────────────
echo "[8/8] Starting services..."
systemctl daemon-reload

systemctl enable intent_gunicorn
systemctl start intent_gunicorn

systemctl enable nginx
systemctl restart nginx

# ── Smoke tests ───────────────────────────────────────────────
echo "=========================================="
echo " Waiting 5s for services to stabilise..."
echo "=========================================="
sleep 5

echo "--- Gunicorn status ---"
systemctl is-active intent_gunicorn \
    && echo "✅ Gunicorn is running" \
    || echo "❌ Gunicorn failed — check: journalctl -u intent_gunicorn -n 50"

echo "--- Nginx status ---"
systemctl is-active nginx \
    && echo "✅ Nginx is running" \
    || echo "❌ Nginx failed — check: journalctl -u nginx -n 50"

echo "--- Health check ---"
curl -s http://127.0.0.1/health \
    && echo "" \
    || echo "❌ Health endpoint failed"

echo "--- Predict smoke test ---"
curl -s -X POST http://127.0.0.1/predict \
    -H "Content-Type: application/json" \
    -d '{"text": "hello"}' \
    && echo "" \
    || echo "❌ Predict endpoint failed"

echo "=========================================="
echo " Setup Complete: $(date)"
echo " Tail logs anytime: tail -f /var/log/userdata.log"
echo "=========================================="
