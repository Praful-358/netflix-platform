#!/bin/bash
set -euxo pipefail

dnf install -y docker git
systemctl enable --now docker

# docker compose v2 plugin
mkdir -p /usr/local/lib/docker/cli-plugins
curl -fsSL "https://github.com/docker/compose/releases/download/v2.29.2/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# SonarQube (Elasticsearch) needs this
echo "vm.max_map_count=262144" > /etc/sysctl.d/99-sonarqube.conf
sysctl --system

# Jenkins home lives at the same path on host and container (see jenkins/docker-compose.yml)
mkdir -p /var/jenkins_home && chown 1000:1000 /var/jenkins_home

mkdir -p /opt/ci
cat > /opt/ci/docker-compose.yml <<'COMPOSE_EOF'
${compose_yml}
COMPOSE_EOF

cat > /opt/ci/Dockerfile <<'DOCKERFILE_EOF'
${jenkins_dockerfile}
DOCKERFILE_EOF

cd /opt/ci
echo "AWS_REGION=${region}" > .env
echo "DOCKER_GID=$(getent group docker | cut -d: -f3)" >> .env
echo "SONAR_DB_PASSWORD=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')" >> .env
chmod 600 .env
docker compose up -d --build
