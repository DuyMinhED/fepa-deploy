@echo off
REM =============================================================================
REM FEPA Automated Deployment Script for Windows
REM =============================================================================
REM Usage: deploy.bat
REM =============================================================================

setlocal enabledelayedexpansion

echo.
echo ========================================
echo FEPA Platform - Auto Deployment Script
echo ========================================
echo.

REM Check if Docker is installed
docker --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker is not installed
    echo Please install Docker first: https://docs.docker.com/get-docker/
    pause
    exit /b 1
)

REM Check if Docker Compose is installed
docker-compose --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Docker Compose is not installed
    echo Please install Docker Compose first: https://docs.docker.com/compose/install/
    pause
    exit /b 1
)

echo [OK] Docker and Docker Compose are installed
echo.

REM Check if .env file exists
if not exist .env (
    echo [WARNING] .env file not found
    echo Creating .env from .env.example...
    
    if exist .env.example (
        copy .env.example .env
        echo [OK] .env created
        echo [WARNING] Please update .env with your configuration
        echo.
        echo Edit .env file and configure:
        echo   - JWT_SECRET
        echo   - JWT_REFRESH_SECRET
        echo   - EMAIL_USER and EMAIL_PASS
        echo   - VNPay credentials
        echo   - GEMINI_API_KEY
        echo   - CORS_ORIGIN
        echo.
        pause
    ) else (
        echo [ERROR] .env.example not found
        pause
        exit /b 1
    )
)

echo [OK] Configuration ready
echo.

REM Ask for action
echo Choose an action:
echo 1) Build and start all services
echo 2) Start services (without rebuild)
echo 3) Stop all services
echo 4) View logs
echo 5) Restart all services
echo 6) Clean up (remove containers and volumes)
echo.

set /p choice="Enter your choice (1-6): "

if "%choice%"=="1" (
    echo [INFO] Building Docker images...
    docker-compose build
    
    echo [INFO] Starting services...
    docker-compose up -d
    
    echo.
    echo [OK] Services are starting
    echo.
    echo Waiting for services to be ready...
    timeout /t 10 /nobreak
    
    echo.
    docker-compose ps
    echo.
    
    echo Service URLs:
    echo   API Gateway: http://localhost:3000
    echo   Auth Service: http://localhost:3001
    echo   Expense Service: http://localhost:3002
    echo   Budget Service: http://localhost:3003
    echo   Blog Service: http://localhost:3004
    echo   Subscription Service: http://localhost:3005
    echo   Notification Service: http://localhost:3006
    echo   OCR Service: http://localhost:3007
    echo   AI Service: http://localhost:3008
    echo   Payment Service: http://localhost:3101
    echo   Socket Gateway: http://localhost:3102
    echo   RabbitMQ Management: http://localhost:15672 (user: fepa, pass: fepa123)
    echo.
    echo [INFO] View logs with: docker-compose logs -f
) else if "%choice%"=="2" (
    echo [INFO] Starting services (no rebuild)...
    docker-compose up -d
    
    echo [OK] Services started
    docker-compose ps
) else if "%choice%"=="3" (
    echo [INFO] Stopping services...
    docker-compose down
    
    echo [OK] Services stopped
) else if "%choice%"=="4" (
    echo [INFO] Showing logs...
    docker-compose logs -f
) else if "%choice%"=="5" (
    echo [INFO] Restarting services...
    docker-compose restart
    
    echo [OK] Services restarted
    docker-compose ps
) else if "%choice%"=="6" (
    echo [WARNING] This will remove all containers and volumes!
    set /p confirm="Are you sure? (yes/no): "
    
    if "!confirm!"=="yes" (
        echo [INFO] Cleaning up...
        docker-compose down -v
        
        echo [OK] Cleanup complete
    ) else (
        echo Cleanup cancelled
    )
) else (
    echo [ERROR] Invalid choice
    pause
    exit /b 1
)

echo.
echo [OK] Done!
echo.
pause
