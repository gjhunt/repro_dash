#!/bin/bash
# Create directories if needed
mkdir -p /etc/ssl/certs /etc/ssl/private

# Generate fresh self-signed cert at startup
mkcert -key-file /etc/ssl/private/localhost-key.pem \
       -cert-file /etc/ssl/certs/localhost.pem \
       localhost 127.0.0.1 ::1 > /root/.logs/cert_.log 2>&1