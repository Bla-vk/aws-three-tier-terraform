#!/bin/bash
# Runs once, as root, when an app server first boots.
# Terraform fills in the db_host, db_name, db_secret_arn, region, app_py and app_requirements placeholders first.
set -eu
exec > >(tee /var/log/user-data.log) 2>&1

# Retry a command a few times: the NAT gateway can take a moment to carry traffic.
retry() {
  for attempt in 1 2 3 4 5; do
    "$@" && return 0
    echo "Attempt $attempt failed: $*"
    sleep 15
  done
  return 1
}

mkdir -p /opt/app

cat > /opt/app/app.py <<'APP_EOF'
${app_py}
APP_EOF

cat > /opt/app/requirements.txt <<'REQ_EOF'
${app_requirements}
REQ_EOF

retry dnf install -y python3-pip
retry pip3 install -r /opt/app/requirements.txt

cat > /etc/systemd/system/app.service <<'UNIT_EOF'
[Unit]
Description=Three-tier demo app
After=network-online.target
Wants=network-online.target

[Service]
Environment=DB_HOST=${db_host}
Environment=DB_NAME=${db_name}
Environment=DB_SECRET_ARN=${db_secret_arn}
Environment=AWS_DEFAULT_REGION=${region}
WorkingDirectory=/opt/app
ExecStart=/usr/local/bin/gunicorn --workers 2 --bind 0.0.0.0:8000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
UNIT_EOF

systemctl daemon-reload
systemctl enable --now app.service