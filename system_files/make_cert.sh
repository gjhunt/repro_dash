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

# Copy to user-accessible certs directory
mkdir -p ${CONTAINER_HOME}/.certs
cp /etc/ssl/certs/localhost.pem ${CONTAINER_HOME}/.certs/
cp /etc/ssl/private/localhost-key.pem ${CONTAINER_HOME}/.certs/
chown -R ${CONTAINER_USER}:${CONTAINER_USER} ${CONTAINER_HOME}/.certs
chmod 700 ${CONTAINER_HOME}/.certs
chmod 600 ${CONTAINER_HOME}/.certs/localhost-key.pem
