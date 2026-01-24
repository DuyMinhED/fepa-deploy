#!/bin/bash

# =============================================================================
# FEPA VPS Service Rebuild & Restart Script
# =============================================================================
# Script này rebuild image docker và khởi động lại các service bị lỗi
# Chạy trên VPS: bash rebuild-services.sh
# =============================================================================

set -e

echo "═════════════════════════════════════════════════════════════════════"
echo "  🔨 FEPA Service Rebuild & Restart Tool"
echo "═════════════════════════════════════════════════════════════════════"
echo ""

PROJECT_DIR="/home/fepa-project"
cd "$PROJECT_DIR" || exit 1

# Services to rebuild (those that failed)
FAILED_SERVICES=(
    "notification-service"
    "blog-service"
    "expense-service"
    "budget-service"
    "ocr-service"
    "ai-service"
)

# =============================================================================
# Step 1: Verify network exists
# =============================================================================
echo "📋 Step 1: Verify Docker Network"
if docker network ls | grep -q "fepa-network"; then
    echo "✓ fepa-network exists"
else
    echo "✗ fepa-network not found. Creating..."
    docker network create fepa-network
    echo "✓ fepa-network created"
fi

# =============================================================================
# Step 2: Check and start infrastructure if needed
# =============================================================================
echo ""
echo "📋 Step 2: Verify Infrastructure Services"
cd "$PROJECT_DIR/deployment"

for container in fepa-mongodb fepa-postgres fepa-rabbitmq; do
    if docker ps | grep -q "$container"; then
        echo "✓ $container is running"
    else
        echo "⚠ $container is not running. Starting..."
        docker-compose up -d
        sleep 5
    fi
done

# =============================================================================
# Step 3: Pull latest code and rebuild failed services
# =============================================================================
echo ""
echo "📋 Step 3: Update Code & Rebuild Services"

for service in "${FAILED_SERVICES[@]}"; do
    echo ""
    echo "🔄 Processing: $service"
    
    if [ ! -d "$PROJECT_DIR/$service" ]; then
        echo "⚠ Directory not found: $PROJECT_DIR/$service"
        continue
    fi
    
    cd "$PROJECT_DIR/$service"
    
    # Pull latest code
    echo "  → Pulling latest code..."
    git pull
    
    # Rebuild image
    echo "  → Rebuilding Docker image..."
    docker-compose build --no-cache
    
    # Start service
    echo "  → Starting service..."
    docker-compose up -d
    
    # Wait for service to start
    sleep 3
    
    # Check status
    if docker ps | grep -q "$service"; then
        echo "✓ $service is now running"
    else
        echo "⚠ $service may still be starting. Check logs with:"
        echo "  docker logs -f $(docker ps -a --filter 'name='$service --format '{{.Names}}' | head -1)"
    fi
done

# =============================================================================
# Step 4: Health checks
# =============================================================================
echo ""
echo "📋 Step 4: Performing Health Checks"

declare -A service_ports=(
    ["notification-service"]=3006
    ["blog-service"]=3004
    ["expense-service"]=3002
    ["budget-service"]=3003
    ["ocr-service"]=3007
    ["ai-service"]=3008
)

echo ""
echo "Waiting 10 seconds for services to fully initialize..."
sleep 10

for service in "${FAILED_SERVICES[@]}"; do
    port=${service_ports[$service]}
    
    response=$(curl -s -w "\n%{http_code}" http://localhost:$port/health 2>/dev/null | tail -1)
    
    if [ "$response" = "200" ] || [ "$response" = "404" ]; then
        echo "✓ $service (port $port) - HTTP $response"
    else
        echo "⚠ $service (port $port) - No response yet"
        echo "  Check logs: docker logs -f \$(docker ps -a --filter 'name=$service' --format '{{.Names}}' | head -1)"
    fi
done

# =============================================================================
# Step 5: Summary
# =============================================================================
echo ""
echo "═════════════════════════════════════════════════════════════════════"
echo "  ✅ Rebuild Complete!"
echo "═════════════════════════════════════════════════════════════════════"
echo ""
echo "Next steps:"
echo "1. Check service logs: docker logs -f <container-name>"
echo "2. Run health check script: bash diagnostic.sh"
echo "3. Test API: curl http://localhost:3000/health"
echo ""
echo "Generated: $(date)"
echo ""
