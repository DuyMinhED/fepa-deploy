#!/bin/bash

# =============================================================================
# FEPA Automated Deployment Script
# =============================================================================
# Sử dụng: bash deploy.sh
# =============================================================================

set -e  # Exit on error

echo "========================================"
echo "FEPA Platform - Auto Deployment Script"
echo "========================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker is not installed${NC}"
    echo "Please install Docker first: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ Docker Compose is not installed${NC}"
    echo "Please install Docker Compose first: https://docs.docker.com/compose/install/"
    exit 1
fi

echo -e "${GREEN}✓ Docker and Docker Compose are installed${NC}"
echo ""

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}⚠️  .env file not found${NC}"
    echo "Creating .env from .env.example..."
    
    if [ -f .env.example ]; then
        cp .env.example .env
        echo -e "${GREEN}✓ .env created${NC}"
        echo -e "${YELLOW}⚠️  Please update .env with your configuration${NC}"
        echo ""
        echo "Edit .env file and configure:"
        echo "  - JWT_SECRET"
        echo "  - JWT_REFRESH_SECRET"
        echo "  - EMAIL_USER and EMAIL_PASS"
        echo "  - VNPay credentials"
        echo "  - GEMINI_API_KEY"
        echo "  - CORS_ORIGIN"
        echo ""
        read -p "Press Enter after updating .env file... "
    else
        echo -e "${RED}❌ .env.example not found${NC}"
        exit 1
    fi
fi

# Load environment variables
set -a
source .env
set +a

echo -e "${GREEN}✓ Environment loaded${NC}"
echo ""

# Ask for action
echo "Choose an action:"
echo "1) Build and start all services"
echo "2) Start services (without rebuild)"
echo "3) Stop all services"
echo "4) View logs"
echo "5) Restart all services"
echo "6) Clean up (remove containers and volumes)"
echo ""
read -p "Enter your choice (1-6): " choice

case $choice in
    1)
        echo -e "${YELLOW}🔨 Building Docker images...${NC}"
        docker-compose build
        
        echo -e "${YELLOW}🚀 Starting services...${NC}"
        docker-compose up -d
        
        echo ""
        echo -e "${GREEN}✓ Services are starting${NC}"
        echo ""
        echo "Waiting for services to be ready..."
        sleep 10
        
        echo ""
        docker-compose ps
        echo ""
        
        echo "Service URLs:"
        echo "  API Gateway: http://localhost:3000"
        echo "  Auth Service: http://localhost:3001"
        echo "  Expense Service: http://localhost:3002"
        echo "  Budget Service: http://localhost:3003"
        echo "  Blog Service: http://localhost:3004"
        echo "  Subscription Service: http://localhost:3005"
        echo "  Notification Service: http://localhost:3006"
        echo "  OCR Service: http://localhost:3007"
        echo "  AI Service: http://localhost:3008"
        echo "  Payment Service: http://localhost:3101"
        echo "  Socket Gateway: http://localhost:3102"
        echo "  RabbitMQ Management: http://localhost:15672 (user: fepa, pass: fepa123)"
        echo ""
        echo -e "${YELLOW}View logs with:${NC} docker-compose logs -f"
        ;;
        
    2)
        echo -e "${YELLOW}🚀 Starting services (no rebuild)...${NC}"
        docker-compose up -d
        
        echo -e "${GREEN}✓ Services started${NC}"
        docker-compose ps
        ;;
        
    3)
        echo -e "${YELLOW}⏹️  Stopping services...${NC}"
        docker-compose down
        
        echo -e "${GREEN}✓ Services stopped${NC}"
        ;;
        
    4)
        echo -e "${YELLOW}📋 Showing logs...${NC}"
        docker-compose logs -f
        ;;
        
    5)
        echo -e "${YELLOW}🔄 Restarting services...${NC}"
        docker-compose restart
        
        echo -e "${GREEN}✓ Services restarted${NC}"
        docker-compose ps
        ;;
        
    6)
        echo -e "${RED}⚠️  Warning: This will remove all containers and volumes!${NC}"
        read -p "Are you sure? (yes/no): " confirm
        
        if [ "$confirm" = "yes" ]; then
            echo -e "${YELLOW}🗑️  Cleaning up...${NC}"
            docker-compose down -v
            
            echo -e "${GREEN}✓ Cleanup complete${NC}"
        else
            echo "Cleanup cancelled"
        fi
        ;;
        
    *)
        echo -e "${RED}❌ Invalid choice${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${GREEN}✓ Done!${NC}"
