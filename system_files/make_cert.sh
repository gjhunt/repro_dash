#!/bin/bash
set -e

# Ensure directories
mkdir -p /etc/ssl/certs /etc/ssl/private /root/.logs

# Remove old certs if present
rm -f /etc/ssl/private/localhost-key.pem /etc/ssl/certs/localhost.pem

# Generate new self-signed cert
mkcert -key-file /etc/ssl/private/localhost-key.pem \
       -cert-file /etc/ssl/certs/localhost.pem \
       localhost 127.0.0.1 ::1 > /root/.logs/cert_.log 2>&1

# Copy to rep-accessible certs directory
mkdir -p /home/rep/.certs
cp /etc/ssl/certs/localhost.pem /home/rep/.certs/
cp /etc/ssl/private/localhost-key.pem /home/rep/.certs/
chown -R rep:rep /home/rep/.certs
chmod 700 /home/rep/.certs
chmod 600 /home/rep/.certs/localhost-key.pem
