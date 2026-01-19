# 🚀 FEPA - Consolidated Docker Deployment

Một file `docker-compose.yml` duy nhất gộp tất cả các microservices và infrastructure của FEPA platform để deploy lên VPS.

## 📦 Các Services Bao Gồm

### Infrastructure (Database & Message Broker)

- **MongoDB** - NoSQL database cho Auth, Subscription, Notification, Payment services
- **PostgreSQL** - Relational database cho Expense, Budget, Blog, OCR, AI services
- **RabbitMQ** - Message broker cho inter-service communication

### Microservices

| Service                  | Port | Database   | Mô tả                           |
| ------------------------ | ---- | ---------- | ------------------------------- |
| **API Gateway**          | 3000 | -          | Entry point cho tất cả requests |
| **Auth Service**         | 3001 | MongoDB    | Xác thực & quản lý người dùng   |
| **Expense Service**      | 3002 | PostgreSQL | Quản lý chi tiêu                |
| **Budget Service**       | 3003 | PostgreSQL | Quản lý ngân sách               |
| **Blog Service**         | 3004 | PostgreSQL | Quản lý blog                    |
| **Subscription Service** | 3005 | MongoDB    | Quản lý gói đăng ký             |
| **Notification Service** | 3006 | MongoDB    | Gửi thông báo                   |
| **OCR Service**          | 3007 | PostgreSQL | Nhận dạng văn bản hình ảnh      |
| **AI Service**           | 3008 | PostgreSQL | AI/ML services (Gemini)         |
| **Payment Service**      | 3101 | MongoDB    | Xử lý thanh toán (VNPay)        |
| **Socket Gateway**       | 3102 | -          | Real-time communication         |

## 🚀 Quick Start

### Yêu Cầu

- Docker & Docker Compose
- Git
- Ports 3000-3102 khả dụng

### Deploy Steps

#### 1. Clone Repository

```bash
git clone <your-repo-url>
cd fepa
```

#### 2. Cấu Hình Environment

```bash
# Copy file cấu hình mẫu
cp .env.example .env

# Chỉnh sửa .env với thông tin thực tế
# Quan trọng: Cập nhật JWT_SECRET, GEMINI_API_KEY, VNPay credentials, etc.
nano .env
```

#### 3. Deploy

**Linux/Mac:**

```bash
bash deploy.sh
# Chọn option 1 để build và start
```

**Windows:**

```cmd
deploy.bat
REM Chọn option 1 để build và start
```

**Manual:**

```bash
# Build all services (10-15 minutes)
docker-compose build

# Start tất cả services
docker-compose up -d

# Kiểm tra trạng thái
docker-compose ps

# View logs
docker-compose logs -f
```

## 📋 File Structure

```
fepa/
├── docker-compose.yml          # Consolidated compose file
├── .env.example                # Environment configuration template
├── deploy.sh                   # Automated deployment script (Linux/Mac)
├── deploy.bat                  # Automated deployment script (Windows)
├── DEPLOYMENT_GUIDE.md         # Detailed deployment guide
├── README.md                   # This file
│
├── ai-service/                 # AI/ML services
├── api-gateway/                # API Gateway entry point
├── auth-service/               # Authentication service
├── blog-service/               # Blog management
├── budget-service/             # Budget management
├── expense-service/            # Expense tracking
├── notification-service/       # Notification sender
├── ocr-service/                # OCR processing
├── payment-service/            # Payment processing
├── socket-gateway/             # WebSocket gateway
├── subscription-service/       # Subscription management
│
└── deployment/                 # Infrastructure configs
    ├── init-multiple-dbs.sh    # PostgreSQL initialization
    └── ...
```

## 🔧 Environment Variables

Cấu hình trong `.env`:

```env
# JWT Authentication
JWT_SECRET=your-secret-key-here
JWT_REFRESH_SECRET=your-refresh-secret
JWT_EXPIRATION=24h

# Email (cho Auth Service)
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=your-app-password

# VNPay (cho Payment Service)
VNP_TMN_CODE=your-code
VNP_HASH_SECRET=your-secret
VNP_URL=https://sandbox.vnpayment.vn/paygate/pay.html
VNP_RETURN_URL=https://your-domain.com/payment/callback

# Gemini AI (cho AI Service)
GEMINI_API_KEY=your-api-key
GEMINI_MODEL=gemini-pro

# CORS
CORS_ORIGIN=https://your-frontend-domain.com
```

## 📊 Service Health Check

Tất cả services có health checks tự động:

```bash
# Kiểm tra tất cả containers
docker-compose ps

# MongoDB health
docker-compose exec mongodb mongosh --eval "db.adminCommand('ping')"

# PostgreSQL health
docker-compose exec postgres pg_isready -U fepa

# RabbitMQ health
docker-compose exec rabbitmq rabbitmq-diagnostics ping
```

## 🔄 Thường Dùng Commands

```bash
# View logs
docker-compose logs -f                          # Tất cả
docker-compose logs -f api-gateway              # Một service

# Start/Stop
docker-compose start                            # Start stopped services
docker-compose stop                             # Stop running services
docker-compose restart                          # Restart services

# Rebuild
docker-compose build api-gateway                # Rebuild một service
docker-compose up -d api-gateway                # Rebuild và start

# Cleanup
docker-compose down                             # Stop và remove containers
docker-compose down -v                          # Cũng xóa volumes (xóa data!)

# Database access
docker-compose exec mongodb mongosh             # MongoDB shell
docker-compose exec postgres psql -U fepa       # PostgreSQL shell

# Xem resource usage
docker stats
```

## 🐛 Troubleshooting

### Services không start

```bash
# Xem chi tiết logs
docker-compose logs

# Kiểm tra network
docker network inspect fepa-network

# Restart tất cả
docker-compose down -v
docker-compose up -d
```

### Database connection errors

- Chắc chắn PostgreSQL/MongoDB đã start: `docker-compose ps`
- Kiểm tra credentials trong `.env`
- Xem logs: `docker-compose logs postgres` hoặc `docker-compose logs mongodb`

### Port conflicts

```bash
# Tìm service sử dụng port
lsof -i :3000

# Hoặc đổi port trong docker-compose.yml
```

### Memory issues

```bash
# Tăng memory limit cho Docker:
# - Windows: Docker Desktop > Settings > Resources
# - Linux: Edit docker daemon config

# Check current usage
docker stats
```

## 🔐 Security Recommendations

1. **Đổi credentials mặc định:**
   - MongoDB: `fepa:fepa123`
   - PostgreSQL: `fepa:fepa123`
   - RabbitMQ: `fepa:fepa123`

2. **Sử dụng HTTPS:**
   - Cấu hình SSL certificate (Let's Encrypt)
   - Redirect HTTP → HTTPS

3. **Environment variables:**
   - Không commit `.env` file
   - Sử dụng secret management tools

4. **Firewall:**
   - Chỉ expose ports cần thiết
   - Sử dụng AWS Security Groups hoặc VPS firewall

5. **Regular backups:**

```bash
# PostgreSQL
docker-compose exec postgres pg_dump -U fepa fepa_expense > backup.sql

# MongoDB
docker-compose exec mongodb mongodump --out /dump
```

## 📈 Performance Tuning

### PostgreSQL

Chỉnh sửa `docker-compose.yml` để add:

```yaml
environment:
  - POSTGRES_INITDB_ARGS=-c max_connections=200 -c shared_buffers=256MB
```

### MongoDB

```yaml
command: --replSet rs0 --cacheSizeGB 4 --wiredTigerCacheSizeGB 2
```

### RabbitMQ

```yaml
environment:
  - RABBITMQ_VM_MEMORY_HIGH_WATERMARK=256MB
```

## 📞 Support & Documentation

- Detailed deployment guide: [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
- Individual service docs: Xem `README.md` trong mỗi service folder
- Postman collections: Xem `*-collection.json` files

## 📝 Version History

- **v2.0** (Jan 2026): Consolidated docker-compose.yml
- **v1.0** (Earlier): Individual docker-compose files per service

## 📄 License

[Your License Here]

---

**Last Updated:** January 2026
