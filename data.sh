#!/bin/bash

yum install -y httpd mod_ssl

SSL_DIR="/etc/httpd/tls"
mkdir -p "$SSL_DIR"

cat > "$SSL_DIR/req.cnf" <<'EOF'
[ req ]
default_bits       = 2048
default_md         = sha256
prompt             = no
distinguished_name = dn
req_extensions     = ext

[ dn ]
C  = UA
ST = Lviv
L  = Lviv
O  = MarkiyanCorp
OU = DevOps
CN = my-ec2-instance

[ ext ]
subjectAltName = @alt

[ alt ]
DNS.1 = my-ec2-instance
IP.1  = 127.0.0.1
EOF

openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout "$SSL_DIR/priv.key" \
    -out "$SSL_DIR/cert.crt" \
    -config "$SSL_DIR/req.cnf"

chmod 600 "$SSL_DIR/priv.key"
chmod 644 "$SSL_DIR/cert.crt"

cat > /var/www/html/index.html <<'EOF'
<h1>
    Vladyka Markiyan lab8
</h1>
EOF

cat > /etc/httpd/conf.d/ssl-custom.conf <<EOF
<VirtualHost *:443>
    DocumentRoot /var/www/html

    SSLEngine on
    SSLCertificateFile    $SSL_DIR/cert.crt
    SSLCertificateKeyFile $SSL_DIR/priv.key

    <Directory /var/www/html>
        Require all granted
        AllowOverride All
    </Directory>
</VirtualHost>
EOF

cat > /etc/httpd/conf.d/http-redirect.conf <<'EOF'
<VirtualHost *:80>
    DocumentRoot /var/www/html

    RewriteEngine On
    RewriteCond %{HTTPS} off
    RewriteRule ^(.*)$ https://%{HTTP_HOST}/$1 [R=301,L]
</VirtualHost>
EOF

sed -i 's/#LoadModule rewrite_module/LoadModule rewrite_module/' /etc/httpd/conf.modules.d/00-base.conf || true


systemctl restart httpd
