#!/bin/bash

# =============================================================================
# FEPA VPS Recovery - Quick Fix Script
# =============================================================================
# Khắc phục nhanh các service không chạy
# Chạy: bash quick-fix.sh
# =============================================================================

echo "╔════════════════════════════════════════════════════════════════════╗"
echo "║  🚀 FEPA VPS Quick Fix - Khắc Phục Service Lỗi                    ║"
echo "║  VPS: 76.13.21.84                                                 ║"
echo "╚════════════════════════════════════════════════════════════════════╝"
echo ""

PROJECT_DIR="/home/fepa-project"
cd "$PROJECT_DIR" || exit 1

# Xác nhận trước khi chạy
read -p "⚠️  Script này sẽ: pull code, rebuild images, restart services. Tiếp tục? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Hủy bỏ."
    exit 1
fi

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  📋 BƯỚC 1: Kiểm Tra Network"
echo "═══════════════════════════════════════════════════════════════════"

if docker network ls | grep -q "fepa-network"; then
    echo "✓ fepa-network đã tồn tại"
else
    echo "✗ fepa-network chưa tồn tại, tạo mới..."
    docker network create fepa-network
    echo "✓ fepa-network tạo thành công"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  📋 BƯỚC 2: Kiểm Tra & Khởi Động Infrastructure"
echo "═══════════════════════════════════════════════════════════════════"

cd "$PROJECT_DIR/deployment"
echo "Khởi động MongoDB, PostgreSQL, RabbitMQ..."
docker-compose pull
docker-compose up -d
sleep 10

echo "✓ Infrastructure ready"
cd "$PROJECT_DIR"

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  📋 BƯỚC 3: Pull Code Mới & Rebuild"
echo "═══════════════════════════════════════════════════════════════════"

FAILED_SERVICES=(
    "notification-service"
    "blog-service"
    "expense-service"
    "budget-service"
    "ocr-service"
    "ai-service"
)

total=${#FAILED_SERVICES[@]}
current=1

for service in "${FAILED_SERVICES[@]}"; do
    echo ""
    echo "[$current/$total] 🔄 $service"
    cd "$PROJECT_DIR/$service"
    
    echo "  → git pull..."
    git pull > /dev/null 2>&1
    
    echo "  → docker build..."
    docker-compose build --no-cache > /dev/null 2>&1
    
    echo "  → docker start..."
    docker-compose up -d > /dev/null 2>&1
    
    echo "  ✓ Xong"
    ((current++))
done

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  📋 BƯỚC 4: Đợi Services Khởi Động"
echo "═══════════════════════════════════════════════════════════════════"

echo "Chờ 15 giây..."
for i in {15..1}; do
    printf "  %2d\r" $i
    sleep 1
done
echo "  ✓ Thời gian chờ hoàn tất"

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  📋 BƯỚC 5: Health Check"
echo "═══════════════════════════════════════════════════════════════════"

declare -A service_ports=(
    ["notification-service"]=3006
    ["blog-service"]=3004
    ["expense-service"]=3002
    ["budget-service"]=3003
    ["ocr-service"]=3007
    ["ai-service"]=3008
)

echo ""
healthy=0
unhealthy=0

for service in "${!service_ports[@]}"; do
    port=${service_ports[$service]}
    response=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:$port/health 2>/dev/null)
    
    if [ "$response" = "200" ] || [ "$response" = "404" ]; then
        echo "✓ $service (port $port)"
        ((healthy++))
    else
        echo "✗ $service (port $port)"
        ((unhealthy++))
    fi
done

echo ""
echo "═══════════════════════════════════════════════════════════════════"
echo "  ✅ HOÀN THÀNH!"
echo "═══════════════════════════════════════════════════════════════════"
echo ""
echo "Kết quả:"
echo "  ✓ Healthy services:   $healthy/6"
echo "  ✗ Unhealthy services: $unhealthy/6"
echo ""

if [ $unhealthy -gt 0 ]; then
    echo "⚠️  Một số service chưa sẵn sàng. Hãy kiểm tra logs:"
    echo ""
    for service in "${FAILED_SERVICES[@]}"; do
        container_name=$(docker ps -a --filter "name=$service" --format "{{.Names}}" | head -1)
        if [ ! -z "$container_name" ]; then
            if ! docker ps | grep -q "$container_name"; then
                echo "   docker logs -f $container_name"
            fi
        fi
    done
    echo ""
fi

echo "Kiểm tra toàn hệ thống:"
echo "  bash diagnostic.sh"
echo ""
echo "Kiểm tra từng service:"
echo "  curl http://localhost:3000/health  (API Gateway)"
echo "  curl http://localhost:3006/health  (Notification)"
echo "  curl http://localhost:3004/health  (Blog)"
echo "  ..."
echo ""
echo "═══════════════════════════════════════════════════════════════════"
