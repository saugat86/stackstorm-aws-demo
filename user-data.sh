#!/bin/bash
set -e

apt-get update
apt-get upgrade -y


apt-get install -y ca-certificates curl gnupg lsb-release
mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Start Docker service
systemctl enable docker
systemctl start docker

# Add ubuntu user to docker group
usermod -aG docker ubuntu

# Create directory for StackStorm
mkdir -p /opt/stackstorm
cd /opt/stackstorm

# Create docker-compose.yml
cat > docker-compose.yml <<'EOF'
version: '3.8'

services:
  mongo:
    image: mongo:4.4
    container_name: st2-mongo
    environment:
      - MONGO_INITDB_DATABASE=st2
    volumes:
      - mongo-data:/data/db
    networks:
      - st2-network
    restart: unless-stopped

  rabbitmq:
    image: rabbitmq:3-management
    container_name: st2-rabbitmq
    environment:
      - RABBITMQ_DEFAULT_USER=st2
      - RABBITMQ_DEFAULT_PASS=st2pass
    volumes:
      - rabbitmq-data:/var/lib/rabbitmq
    networks:
      - st2-network
    restart: unless-stopped
    ports:
      - "15672:15672"

  postgres:
    image: postgres:13
    container_name: st2-postgres
    environment:
      - POSTGRES_DB=mistral
      - POSTGRES_USER=mistral
      - POSTGRES_PASSWORD=mistralpass
    volumes:
      - postgres-data:/var/lib/postgresql/data
    networks:
      - st2-network
    restart: unless-stopped

  redis:
    image: redis:6
    container_name: st2-redis
    volumes:
      - redis-data:/data
    networks:
      - st2-network
    restart: unless-stopped

  st2api:
    image: stackstorm/st2api:latest
    container_name: st2-api
    depends_on:
      - mongo
      - rabbitmq
    environment:
      - ST2_AUTH_URL=http://st2auth:9100
      - ST2_API_URL=http://st2api:9101
      - ST2_STREAM_URL=http://st2stream:9102
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
      - stackstorm-configs:/opt/stackstorm/configs
    networks:
      - st2-network
    restart: unless-stopped

  st2auth:
    image: stackstorm/st2auth:latest
    container_name: st2-auth
    depends_on:
      - mongo
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-configs:/opt/stackstorm/configs
    networks:
      - st2-network
    restart: unless-stopped

  st2stream:
    image: stackstorm/st2stream:latest
    container_name: st2-stream
    depends_on:
      - mongo
      - rabbitmq
    networks:
      - st2-network
    restart: unless-stopped

  st2scheduler:
    image: stackstorm/st2scheduler:latest
    container_name: st2-scheduler
    depends_on:
      - mongo
      - rabbitmq
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
    networks:
      - st2-network
    restart: unless-stopped

  st2workflowengine:
    image: stackstorm/st2workflowengine:latest
    container_name: st2-workflowengine
    depends_on:
      - mongo
      - rabbitmq
      - postgres
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
    networks:
      - st2-network
    restart: unless-stopped

  st2rulesengine:
    image: stackstorm/st2rulesengine:latest
    container_name: st2-rulesengine
    depends_on:
      - mongo
      - rabbitmq
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
    networks:
      - st2-network
    restart: unless-stopped

  st2actionrunner:
    image: stackstorm/st2actionrunner:latest
    container_name: st2-actionrunner
    depends_on:
      - mongo
      - rabbitmq
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
      - /var/run/docker.sock:/var/run/docker.sock
    networks:
      - st2-network
    restart: unless-stopped

  st2garbagecollector:
    image: stackstorm/st2garbagecollector:latest
    container_name: st2-garbagecollector
    depends_on:
      - mongo
    networks:
      - st2-network
    restart: unless-stopped

  st2notifier:
    image: stackstorm/st2notifier:latest
    container_name: st2-notifier
    depends_on:
      - mongo
      - rabbitmq
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
    networks:
      - st2-network
    restart: unless-stopped

  st2web:
    image: stackstorm/st2web:latest
    container_name: st2-web
    depends_on:
      - st2api
      - st2auth
    environment:
      - ST2_AUTH_URL=http://st2auth:9100
      - ST2_API_URL=http://st2api:9101
      - ST2_STREAM_URL=http://st2stream:9102
    networks:
      - st2-network
    ports:
      - "80:80"
      - "443:443"
    restart: unless-stopped

  st2client:
    image: stackstorm/st2actionrunner:latest
    container_name: st2-client
    depends_on:
      - st2api
      - st2auth
    environment:
      - ST2_AUTH_URL=http://st2auth:9100
      - ST2_API_URL=http://st2api:9101
      - ST2_STREAM_URL=http://st2stream:9102
    volumes:
      - stackstorm-packs:/opt/stackstorm/packs
      - stackstorm-virtualenvs:/opt/stackstorm/virtualenvs
    networks:
      - st2-network
    command: /bin/bash
    stdin_open: true
    tty: true

volumes:
  mongo-data:
  rabbitmq-data:
  postgres-data:
  redis-data:
  stackstorm-packs:
  stackstorm-virtualenvs:
  stackstorm-configs:

networks:
  st2-network:
    driver: bridge
EOF

# Start StackStorm
docker compose up -d

# Wait for services to be ready
echo "Waiting for StackStorm services to start..."
sleep 60

# Create default admin user
docker exec st2-client st2 run core.local -- st2 user create st2admin -p 'Ch@ngeMe' || true
docker exec st2-client st2 run core.local -- st2 role create admin || true
docker exec st2-client st2 run core.local -- st2 role grant admin st2admin || true

# Install some useful packs
docker exec st2-client st2 pack install linux || true
docker exec st2-client st2 pack install git || true
docker exec st2-client st2 pack install aws || true

echo "StackStorm installation complete!"
