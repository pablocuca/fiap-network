#!/bin/bash
dnf install -y httpd stress-ng
# 'stress' clássico (usado no roteiro do PDF) via alias para stress-ng
ln -sf /usr/bin/stress-ng /usr/local/bin/stress
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
META() { curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"; }
ID=$(META instance-id); AZ=$(META placement/availability-zone); IP=$(META local-ipv4)
mkdir -p /var/www/html/app
cat > /var/www/html/index.html <<HTML
<html><body style="font-family:sans-serif;background:#eef">
<h1>FIAP-PUBLIC-TG</h1><p>Instancia: $ID</p><p>AZ: $AZ</p><p>IP: $IP</p>
</body></html>
HTML
cat > /var/www/html/app/index.html <<HTML
<html><body style="font-family:sans-serif;background:#efe">
<h1>FIAP-APP-TG</h1><p>Instancia: $ID</p><p>AZ: $AZ</p><p>IP: $IP</p>
</body></html>
HTML
systemctl enable --now httpd
