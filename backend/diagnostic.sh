#!/bin/bash

# =============================================================================
# FEPA VPS Deployment Diagnostic Script
# =============================================================================
# Script này giúp chẩn đoán vấn đề các service không chạy được
# Chạy trên VPS: bash diagnostic.sh
# =============================================================================

set +e

echo "═════════════════════════════════════════════════════════════════════"
echo "  🔍 FEPA Deployment Diagnostic Tool - VPS: 76.13.21.84"
echo "═════════════════════════════════════════════════════════════════════"
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
    else
        echo -e "${RED}✗${NC} $2"
    fi
}

print_section() {
    echo ""
    echo -e "${BLUE}════ $1 ════${NC}"
}

# =============================================================================
# 1. CHECK DOCKER STATUS
# =============================================================================
print_section "1. Docker Status"

docker --version > /dev/null 2>&1
print_status $? "Docker installed"

docker ps > /dev/null 2>&1
print_status $? "Docker daemon running"

# =============================================================================
# 2. CHECK NETWORK
# =============================================================================
print_section "2. Docker Network Check"

docker network ls | grep -q "fepa-network"
print_status $? "fepa-network exists"

if [ $? -eq 0 ]; then
    echo "  Network details:"
    docker network inspect fepa-network | grep -E '"Name"|"Driver"|"Containers"' | head -5
fi

# =============================================================================
# 3. CHECK INFRASTRUCTURE CONTAINERS
# =============================================================================
print_section "3. Infrastructure Containers Status"

services_to_check=(
    "fepa-mongodb:MongoDB"
    "fepa-postgres:PostgreSQL"
    "fepa-rabbitmq:RabbitMQ"
)

for service in "${services_to_check[@]}"; do
    container_name="${service%:*}"
    service_name="${service#*:}"
    
    if docker ps | grep -q "$container_name"; then
        print_status 0 "$service_name (RUNNING)"
    else
        print_status 1 "$service_name (NOT RUNNING or NOT FOUND)"
        echo "    Trying to start..."
        cd /home/fepa-project/deployment
        docker-compose up -d $container_name 2>/dev/null
    fi
done

# =============================================================================
# 4. CHECK MICROSERVICES
# =============================================================================
print_section "4. Microservices Status"

microservices=(
    "fepa-notification-service:notification-service:3006"
    "blog-service:blog-service:3004"
    "expense-service:expense-service:3002"
    "budget-service:budget-service:3003"
    "fepa-ocr-service:ocr-service:3007"
    "fepa-ai-service:ai-service:3008"
    "fepa-api-gateway:api-gateway:3000"
    "fepa-auth-service:auth-service:3001"
    "fepa-payment-service:payment-service:3101"
    "fepa-subscription-service:subscription-service:3005"
    "fepa-socket-gateway:socket-gateway:3102"
)

for service in "${microservices[@]}"; do
    container_name="${service%%:*}"
    service_name="${service#*:}"
    service_name="${service_name%%:*}"
    port="${service##*:}"
    
    if docker ps | grep -q "$container_name"; then
        echo -e "${GREEN}✓${NC} $service_name (RUNNING - port $port)"
    else
        echo -e "${YELLOW}⚠${NC} $service_name (NOT RUNNING)"
        
        # Check if container exists but stopped
        if docker ps -a | grep -q "$container_name"; then
            echo "  → Container exists but stopped. Logs:"
            docker logs --tail 10 "$container_name" 2>&1 | sed 's/^/    /'
        else
            echo "  → Container not found. Need to rebuild."
        fi
    fi
done

# =============================================================================
# 5. HEALTH CHECKS
# =============================================================================
print_section "5. Service Health Checks"

health_checks=(
    "3000:API Gateway"
    "3001:Auth Service"
    "3002:Expense Service"
    "3003:Budget Service"
    "3004:Blog Service"
    "3005:Subscription Service"
    "3006:Notification Service"
    "3007:OCR Service"
    "3008:AI Service"
    "3101:Payment Service"
    "3102:Socket Gateway"
)

for check in "${health_checks[@]}"; do
    port="${check%%:*}"
    service="${check#*:}"
    
    response=$(curl -s -w "\n%{http_code}" http://localhost:$port/health 2>/dev/null | tail -1)
    
    if [ "$response" = "200" ] || [ "$response" = "404" ]; then
        echo -e "${GREEN}✓${NC} $service (port $port) - HTTP $response"
    else
        echo -e "${RED}✗${NC} $service (port $port) - No response or error"
    fi
done

# =============================================================================
# 6. DATABASE CONNECTIVITY
# =============================================================================
print_section "6. Database Connectivity"

# MongoDB
docker exec fepa-mongodb mongosh --eval "db.adminCommand('ping')" > /dev/null 2>&1
print_status $? "MongoDB connection (fepa-mongodb)"

# PostgreSQL
docker exec fepa-postgres psql -U fepa -d fepa -c "SELECT 1;" > /dev/null 2>&1
print_status $? "PostgreSQL connection (fepa-postgres)"

# RabbitMQ
docker exec fepa-rabbitmq rabbitmq-diagnostics -q ping > /dev/null 2>&1
print_status $? "RabbitMQ connection (fepa-rabbitmq)"

# =============================================================================
# 7. DISK SPACE & MEMORY
# =============================================================================
print_section "7. System Resources"

echo "Disk Space:"
df -h / | tail -1 | awk '{printf "  Used: %s / %s (%.1f%%)\n", $3, $2, $5}'

echo ""
echo "Memory:"
free -h | grep "^Mem:" | awk '{printf "  Used: %s / %s (%.1f%%)\n", $3, $2, ($3/$2)*100}'

echo ""
echo "Docker Images Size:"
docker images --filter=reference='*/fepa-*' --format '{{.Repository}}\t{{.Size}}' 2>/dev/null | head -5

# =============================================================================
# 8. TROUBLESHOOTING RECOMMENDATIONS
# =============================================================================
print_section "8. Troubleshooting Actions"

echo "If services are not responding, try these steps (in order):"
echo ""
echo "1️⃣  Rebuild and restart infrastructure:"
echo "   cd /home/fepa-project/deployment"
echo "   docker-compose pull"
echo "   docker-compose up -d"
echo ""
echo "2️⃣  Rebuild all service images:"
echo "   cd /home/fepa-project"
echo "   for dir in *-service socket-gateway api-gateway; do"
echo "     [ -d \"\$dir\" ] && cd \"\$dir\" && docker-compose build --no-cache && docker-compose up -d && cd .."
echo "   done"
echo ""
echo "3️⃣  View service logs:"
echo "   docker logs -f <container-name>"
echo ""
echo "4️⃣  Check if ports are in use:"
echo "   netstat -tulpn | grep LISTEN"
echo ""
echo "5️⃣  Pull latest code:"
echo "   for dir in */; do cd \"\$dir\" && git pull && cd ..; done"
echo ""
echo "6️⃣  Restart everything:"
echo "   docker-compose -f deployment/docker-compose.yml restart"
echo ""

# =============================================================================
# 9. SUMMARY
# =============================================================================
print_section "9. Summary & Next Steps"

running_services=$(docker ps --format '{{.Names}}' | grep -E 'fepa-|blog-|expense-' | wc -l)
total_services=11

echo "Running Services: $running_services / $total_services"
echo ""

if [ $running_services -lt $total_services ]; then
    echo -e "${YELLOW}⚠  Some services are not running.${NC}"
    echo ""
    echo "Most common causes:"
    echo "  1. Images need to be rebuilt (docker-compose build)"
    echo "  2. Network not created (docker network create fepa-network)"
    echo "  3. Database not initialized (check deployment service logs)"
    echo "  4. Port conflicts (another service using the port)"
    echo "  5. Insufficient resources (check disk space and RAM)"
else
    echo -e "${GREEN}✓ All services appear to be running!${NC}"
fi

echo ""
echo "═════════════════════════════════════════════════════════════════════"
echo "  Generated: $(date)"
echo "═════════════════════════════════════════════════════════════════════"
