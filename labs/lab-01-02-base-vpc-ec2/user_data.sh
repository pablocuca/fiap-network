#!/bin/bash
dnf install -y httpd
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
META() { curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"; }
cat > /var/www/html/index.html <<HTML
<html><body style="font-family:sans-serif">
<h1>FIAP - Network &amp; Security</h1>
<p>Instancia: $(META instance-id)</p>
<p>AZ: $(META placement/availability-zone)</p>
<p>IP privado: $(META local-ipv4)</p>
</body></html>
HTML
systemctl enable --now httpd
