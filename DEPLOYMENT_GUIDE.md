# FEPA - Hướng Dẫn Deploy Lên VPS

## 📋 Yêu Cầu Trước Deploy

### Cài Đặt Trên VPS

```bash
# 1. Cập nhật hệ thống
sudo apt update && sudo apt upgrade -y

# 2. Cài Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# 3. Cài Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 4. Kiểm tra cài đặt
docker --version
docker-compose --version
```

## 🚀 Các Bước Deploy

### Step 1: Clone Repository

```bash
cd /home/your-user
git clone <your-repo-url> fepa
cd fepa
```

### Step 2: Cấu Hình Environment

```bash
# Copy file cấu hình mẫu
cp .env.example .env

# Chỉnh sửa file .env với thông tin thực tế
nano .env

# Các biến cần cập nhật:
# - JWT_SECRET (đặt giá trị mạnh)
# - JWT_REFRESH_SECRET
# - EMAIL_USER, EMAIL_PASS (Gmail)
# - VNP_TMN_CODE, VNP_HASH_SECRET (VNPay)
# - GEMINI_API_KEY (Google Gemini)
# - VNP_RETURN_URL (domain thực tế)
# - CORS_ORIGIN (domain frontend)
```

### Step 3: Build và Start Services

```bash
# Build all services (có thể mất 10-15 phút)
docker-compose build

# Start tất cả services
docker-compose up -d

# Kiểm tra logs
docker-compose logs -f
```

### Step 4: Kiểm Tra Health Status

```bash
# Xem trạng thái tất cả container
docker-compose ps

# Kiểm tra logs cụ thể
docker-compose logs api-gateway
docker-compose logs auth-service
docker-compose logs mongodb
docker-compose logs postgres
docker-compose logs rabbitmq
```

## 📊 Service Ports

| Service              | Port  | URL                      |
| -------------------- | ----- | ------------------------ |
| API Gateway          | 3000  | http://your-domain:3000  |
| Auth Service         | 3001  | http://your-domain:3001  |
| Expense Service      | 3002  | http://your-domain:3002  |
| Budget Service       | 3003  | http://your-domain:3003  |
| Blog Service         | 3004  | http://your-domain:3004  |
| Subscription Service | 3005  | http://your-domain:3005  |
| Notification Service | 3006  | http://your-domain:3006  |
| OCR Service          | 3007  | http://your-domain:3007  |
| AI Service           | 3008  | http://your-domain:3008  |
| Payment Service      | 3101  | http://your-domain:3101  |
| Socket Gateway       | 3102  | http://your-domain:3102  |
| RabbitMQ Management  | 15672 | http://your-domain:15672 |
| PostgreSQL           | 5432  | localhost:5432           |
| MongoDB              | 27017 | localhost:27017          |

## 🔒 Cấu Hình Nginx (Optional - Recommended)

Nếu muốn sử dụng Nginx làm reverse proxy:

```nginx
server {
    listen 80;
    server_name your-domain.com www.your-domain.com;

    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com www.your-domain.com;

    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;

    # API Gateway
    location / {
        proxy_pass http://localhost:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # RabbitMQ Management
    location /rabbitmq/ {
        proxy_pass http://localhost:15672/;
        proxy_set_header Host $host;
    }
}
```

## 📝 Database Initialization

Databases sẽ tự động được tạo khi services start lần đầu:

- **PostgreSQL**:
  - `fepa_expense` - Expense Service
  - `fepa_budget` - Budget Service
  - `fepa_blog` - Blog Service
  - `fepa_ocr` - OCR Service
  - `fepa_ai` - AI Service

- **MongoDB**:
  - `fepa_auth` - Auth Service
  - `fepa_subscription` - Subscription Service
  - `fepa_notification` - Notification Service
  - `fepa_payment` - Payment Service

## 🔄 Các Lệnh Thường Dùng

```bash
# Xem logs tất cả services
docker-compose logs -f

# Xem logs một service cụ thể
docker-compose logs -f api-gateway

# Restart một service
docker-compose restart api-gateway

# Dừng tất cả services
docker-compose down

# Dừng và xóa volumes (cảnh báo: xóa dữ liệu)
docker-compose down -v

# Rebuild một service
docker-compose build api-gateway
docker-compose up -d api-gateway

# Xem resource usage
docker stats

# Exec vào container
docker-compose exec mongodb mongosh
docker-compose exec postgres psql -U fepa
```

## 🐛 Troubleshooting

### Services không start

```bash
# Kiểm tra logs
docker-compose logs

# Kiểm tra network
docker network ls
docker network inspect fepa-network

# Kiểm tra volumes
docker volume ls
```

### Database connection errors

```bash
# MongoDB
docker-compose exec mongodb mongosh -u fepa -p fepa123

# PostgreSQL
docker-compose exec postgres psql -U fepa -d fepa_db
```

### RabbitMQ issues

```bash
# Kiểm tra RabbitMQ management
curl -u fepa:fepa123 http://localhost:15672/api/aliveness-test

# Xem logs RabbitMQ
docker-compose logs rabbitmq
```

## 🔐 Security Best Practices

1. **Đổi mật khẩu mặc định** trong `docker-compose.yml`:
   - `fepa:fepa123` → các credentials mạnh

2. **Sử dụng HTTPS**:
   - Cấu hình SSL/TLS certificate (Let's Encrypt)
   - Redirect HTTP → HTTPS

3. **Giới hạn ports**:
   - Chỉ expose ports cần thiết
   - Sử dụng firewall

4. **Environment variables**:
   - Không commit `.env` file
   - Sử dụng secrets management (AWS Secrets Manager, etc.)

5. **Database backups**:

```bash
# PostgreSQL backup
docker-compose exec postgres pg_dump -U fepa fepa_expense > backup_expense.sql

# MongoDB backup
docker-compose exec mongodb mongodump --out /dump
docker cp <container-id>:/dump ./backup
```

## 📈 Scaling (Nếu cần)

Để scale một service:

```bash
# Tăng instances của một service
docker-compose up -d --scale expense-service=3

# Sử dụng load balancer (Nginx) trước các services
```

## 🔔 Monitoring

```bash
# Cài đặt portainer để quản lý containers
docker run -d -p 8000:8000 -p 9000:9000 \
  --name=portainer --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  portainer/portainer-ce

# Truy cập: http://your-domain:9000
```

## 📞 Hỗ Trợ

Nếu gặp vấn đề:

1. Kiểm tra logs: `docker-compose logs`
2. Kiểm tra resource: `docker stats`
3. Restart services: `docker-compose restart`
4. Kiểm tra network: `docker network inspect fepa-network`
