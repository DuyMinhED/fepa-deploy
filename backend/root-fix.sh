#!/bin/bash

# =============================================================================
# FEPA VPS Recovery - Flexible Root Structure
# =============================================================================
# Script này hoạt động với các repo ở root hoặc bất kỳ đường dẫn nào
# Chạy: bash root-fix.sh
# =============================================================================

echo "╔════════════════════════════════════════════════════════════════════╗"
echo "║  🚀 FEPA VPS Service Recovery - Root Structure                    ║"
echo "║  VPS: 76.13.21.84                                                 ║"
echo "╚════════════════════════════════════════════════════════════════════╝"
echo ""

# Current working directory
WORK_DIR="$(pwd)"
echo "Current directory: $WORK_DIR"
echo ""

# Find project root (looking for deployment folder)
if [ -d "deployment" ]; then
    PROJECT_ROOT="$WORK_DIR"
    echo "✓ Found deployment folder in: $PROJECT_ROOT"
elif [ -d "../deployment" ]; then
    PROJECT_ROOT="$(cd .. && pwd)"
    echo "✓ Found deployment folder in: $PROJECT_ROOT"
    cd "$PROJECT_ROOT"
elif [ -d "/home/fepa-project/deployment" ]; then
    PROJECT_ROOT="/home/fepa-project"
    echo "✓ Found deployment folder in: $PROJECT_ROOT"
    cd "$PROJECT_ROOT"
elif [ -d "/root/deployment" ]; then
    PROJECT_ROOT="/root"
    echo "✓ Found deployment folder in: $PROJECT_ROOT"
    cd "$PROJECT_ROOT"
else
    echo "❌ Cannot find deployment folder!"
    echo ""
    echo "Please run this script from the directory containing:"
    echo "  - deployment/"
    echo "  - notification-service/"
    echo "  - blog-service/"
    echo "  - etc."
    echo ""
    exit 1
fi

echo ""

# Ask for confirmation
read -p "⚠️  Continue recovery with root at: $PROJECT_ROOT? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 0
fi

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  STEP 1: Check Network"
echo "═══════════════════════════════════════════════════════════════════"
echo ""

if docker network ls | grep -q "fepa-network"; then
    echo "✓ fepa-network exists"
else
    echo "✗ Creating fepa-network..."
    docker network create fepa-network
    echo "✓ Network created"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  STEP 2: Start Infrastructure (MongoDB, PostgreSQL, RabbitMQ)"
echo "═══════════════════════════════════════════════════════════════════"
echo ""

if [ ! -d "deployment" ]; then
    echo "❌ deployment folder not found in $PROJECT_ROOT"
    exit 1
fi

cd deployment
echo "Pulling images..."
docker-compose pull 2>&1 | grep -v "Pulling\|Waiting" || true

echo "Starting services..."
docker-compose up -d

echo "Waiting 25 seconds for databases..."
sleep 25

cd "$PROJECT_ROOT"
echo "✓ Infrastructure ready"
echo ""

# List of services
SERVICES=(
    "notification-service"
    "blog-service"
    "expense-service"
    "budget-service"
    "ocr-service"
    "ai-service"
)

echo "═══════════════════════════════════════════════════════════════════"
echo "  STEP 3: Update Code & Rebuild Services"
echo "═══════════════════════════════════════════════════════════════════"
echo ""

count=1
total=${#SERVICES[@]}
failed_services=()

for service in "${SERVICES[@]}"; do
    if [ ! -d "$service" ]; then
        echo "[$count/$total] ⚠️  $service - NOT FOUND"
        ((count++))
        continue
    fi
    
    echo "[$count/$total] Processing: $service"
    
    cd "$service"
    
    # Pull latest code
    echo "      → git pull..."
    if ! git pull 2>&1 | tail -1; then
        echo "      ⚠️  git pull failed"
    fi
    
    # Rebuild image
    echo "      → docker build (this may take a few minutes)..."
    if docker-compose build --no-cache 2>&1 | tail -1; then
        echo "      → docker-compose up..."
        docker-compose up -d
        echo "      ✓ Done"
    else
        echo "      ❌ Build failed - adding to retry list"
        failed_services+=("$service")
    fi
    
    cd "$PROJECT_ROOT"
    ((count++))
done

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  STEP 4: Waiting for Services"
echo "═══════════════════════════════════════════════════════════════════"
echo ""

echo "⏳ Waiting 20 seconds for services to start..."
sleep 20

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  STEP 5: Health Check"
echo "═══════════════════════════════════════════════════════════════════"
echo ""

declare -A ports=(
    ["notification-service"]=3006
    ["blog-service"]=3004
    ["expense-service"]=3002
    ["budget-service"]=3003
    ["ocr-service"]=3007
    ["ai-service"]=3008
)

healthy=0
unhealthy=0

for service in "${SERVICES[@]}"; do
    port=${ports[$service]}
    
    if timeout 2 bash -c "echo >/dev/tcp/127.0.0.1/$port" 2>/dev/null; then
        response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:$port/health 2>/dev/null || echo "000")
        if [ "$response" = "200" ] || [ "$response" = "404" ]; then
            echo "✓ $service (port $port) - HTTP $response"
            ((healthy++))
        else
            echo "⚠️  $service (port $port) - HTTP $response"
            ((unhealthy++))
        fi
    else
        echo "✗ $service (port $port) - Not responding"
        ((unhealthy++))
    fi
done

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  RESULT"
echo "═══════════════════════════════════════════════════════════════════"
echo ""
echo "Project Root: $PROJECT_ROOT"
echo "Healthy:   $healthy / ${#SERVICES[@]}"
echo "Unhealthy: $unhealthy / ${#SERVICES[@]}"
echo ""

if [ ${#failed_services[@]} -gt 0 ]; then
    echo "⚠️  Build failed for:"
    for service in "${failed_services[@]}"; do
        echo "  - $service"
    done
    echo ""
    echo "Try rebuilding manually:"
    for service in "${failed_services[@]}"; do
        echo "  cd $PROJECT_ROOT/$service && docker-compose build --no-cache && docker-compose up -d"
    done
    echo ""
fi

if [ $unhealthy -gt 0 ]; then
    echo "⚠️  Some services not healthy. Check logs:"
    echo "  docker logs -f <service-name>"
else
    echo "🎉 All services healthy!"
fi

echo ""
echo "Other commands:"
echo "  docker ps                              (list containers)"
echo "  docker logs -f <service-name>         (view logs)"
echo "  bash diagnostic.sh                     (full diagnosis)"
echo ""
