# 🐛 Hướng Dẫn Khắc Phục Các Service Không Chạy Được

## 📋 Tóm Tắt Vấn Đề

Các service sau không phản hồi khi deploy:
- ✗ Notification Service (port 3006)
- ✗ Blog Service (port 3004)
- ✗ Expense Service (port 3002)
- ✗ Budget Service (port 3003)
- ✗ OCR Service (port 3007)
- ✗ AI Service (port 3008)

---

## 🔍 Nguyên Nhân Gốc

### 1. **Dockerfile CMD sai đường dẫn** (ĐANG SỬA)
- **Budget Service, OCR Service**: Chạy `dist/main.js` nhưng file thực tế là `dist/src/main.js`
- **AI Service**: Chạy `./entrypoint.sh` nhưng file không được copy đúng cách

**Dấu hiệu**: Container khởi động nhưng lập tức crash
```
Error: Cannot find module 'dist/main.js'
```

### 2. **Image cũ trên VPS** (CẦN BUILD LẠI)
- Dockerfile đã được sửa trong repository GitHub
- Nhưng Docker image trên VPS vẫn là phiên bản cũ
- Cần rebuild image bằng: `docker-compose build --no-cache`

### 3. **Network không tồn tại**
- Các service cần kết nối đến `fepa-network`
- Nếu network chưa được tạo, service sẽ không thể khởi động

### 4. **Database chưa sẵn sàng**
- PostgreSQL hoặc MongoDB chưa khởi động
- Service không kết nối được, lên lỗi startup

---

## ✅ Giải Pháp

### **Bước 1: Kiểm Tra Tình Trạng Hiện Tại** (2 phút)

Chạy script chẩn đoán trên VPS:

```bash
cd /home/fepa-project
bash diagnostic.sh
```

Script này sẽ:
- ✓ Kiểm tra Docker daemon
- ✓ Kiểm tra network fepa-network
- ✓ Kiểm tra trạng thái các container
- ✓ Chạy health check cho tất cả service
- ✓ Kiểm tra kết nối database
- ✓ Đề xuất hành động khắc phục

---

### **Bước 2: Pull Code Mới** (3 phút)

Code đã được sửa và push lên GitHub:

```bash
cd /home/fepa-project

# Pull code mới cho tất cả service
for dir in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    echo "Pulling $dir..."
    cd "$dir"
    git pull
    cd ..
done
```

**Ghi chú**: Có 3 commit sửa lỗi:
- `ai-service`: Fix entrypoint.sh (dist/main.js → dist/src/main.js)
- `budget-service`: Fix Dockerfile CMD path
- `ocr-service`: Fix Dockerfile CMD path

---

### **Bước 3: Rebuild Docker Images** (15-20 phút)

Docker images cần phải được rebuild để lấy những thay đổi mới:

```bash
cd /home/fepa-project

# Option A: Rebuild tất cả service bị lỗi (Khuyên dùng)
for service in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    echo "Rebuilding $service..."
    cd "$service"
    docker-compose build --no-cache
    cd ..
done
```

Hoặc:

```bash
# Option B: Chạy script rebuild tự động
bash rebuild-services.sh
```

---

### **Bước 4: Khởi Động Lại Services** (5 phút)

```bash
cd /home/fepa-project

# Restart infrastructure (nếu cần)
cd deployment
docker-compose up -d
cd ..

# Restart tất cả service
for service in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    echo "Starting $service..."
    cd "$service"
    docker-compose up -d
    cd ..
done

# Đợi 10 giây cho services khởi động
sleep 10

# Kiểm tra trạng thái
docker ps | grep -E "notification|blog|expense|budget|ocr|ai"
```

---

### **Bước 5: Verify Services Đang Chạy** (2 phút)

```bash
# Chạy lại script chẩn đoán
bash diagnostic.sh
```

Hoặc kiểm tra thủ công:

```bash
# Health check từng service
curl http://localhost:3006/health  # Notification
curl http://localhost:3004/health  # Blog
curl http://localhost:3002/health  # Expense
curl http://localhost:3003/health  # Budget
curl http://localhost:3007/health  # OCR
curl http://localhost:3008/health  # AI
```

---

## 🔧 Troubleshooting Nâng Cao

### Nếu Service Vẫn Không Chạy Sau Rebuild

```bash
# 1. Kiểm tra logs của service
docker logs -f <container-name>

# Ví dụ:
docker logs -f expense-service
```

#### **Lỗi phổ biến và cách khắc phục:**

**1. "Cannot find module 'dist/src/main.js'"**
```bash
# → File build không được generate đúng
# → Fix: Xóa node_modules và rebuild
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

**2. "ECONNREFUSED 127.0.0.1:5432"**
```bash
# → PostgreSQL không chạy
# → Fix:
cd deployment
docker-compose up -d postgres
sleep 10
cd ../expense-service
docker-compose up -d
```

**3. "ECONNREFUSED 127.0.0.1:27017"**
```bash
# → MongoDB không chạy
# → Fix:
cd deployment
docker-compose up -d mongodb
sleep 10
cd ../notification-service
docker-compose up -d
```

**4. "Port already in use"**
```bash
# → Port bị chiếm bởi process khác
# → Tìm process:
netstat -tulpn | grep :3006

# → Kill process (thay PID):
kill -9 <PID>
```

**5. "Database does not exist"**
```bash
# → Database chưa được initialize
# → Fix: Khởi động lại infrastructure
cd deployment
docker-compose down
docker-compose up -d
sleep 30
```

---

## 📊 Deployment Status Tóm Tắt

| Service | Port | Vấn Đề | Giải Pháp |
|---------|------|--------|----------|
| Notification | 3006 | Dockerfile CMD | ✓ Pull code mới + rebuild |
| Blog | 3004 | NestJS path | ✓ Pull code mới + rebuild |
| Expense | 3002 | NestJS path | ✓ Pull code mới + rebuild |
| Budget | 3003 | Dockerfile CMD | ✓ Pull code mới + rebuild |
| OCR | 3007 | Dockerfile CMD | ✓ Pull code mới + rebuild |
| AI | 3008 | entrypoint.sh | ✓ Pull code mới + rebuild |

---

## 📞 Kiểm Tra Toàn Bộ Hệ Thống

Sau khi hoàn thành rebuild, chạy health check đầy đủ:

```bash
#!/bin/bash
echo "🔍 Full System Health Check - $(date)"
echo ""

# Check all services
for port in 3000 3001 3002 3003 3004 3005 3006 3007 3008 3101 3102; do
    service=$(curl -s -w "" http://localhost:$port/health 2>/dev/null)
    if [ $? -eq 0 ]; then
        echo "✓ Port $port - OK"
    else
        echo "✗ Port $port - NOT RESPONDING"
    fi
done

echo ""
echo "Docker containers:"
docker ps --format 'table {{.Names}}\t{{.Status}}'
```

---

## 🚀 Full Deploy Command (One-Liner)

Nếu muốn làm toàn bộ từ đầu:

```bash
cd /home/fepa-project && \
echo "=== Pulling code ===" && \
for dir in */; do cd "$dir" && git pull && cd ..; done && \
echo "=== Rebuilding services ===" && \
for service in notification-service blog-service expense-service budget-service ocr-service ai-service; do \
    cd "$service" && docker-compose build --no-cache && docker-compose up -d && cd .. ; \
done && \
echo "=== Waiting 15s ===" && \
sleep 15 && \
echo "=== Health Check ===" && \
bash diagnostic.sh
```

---

## ⏰ Timeline Dự Kiến

| Bước | Thời Gian | Hành Động |
|------|-----------|----------|
| 1. Kiểm tra | 2 phút | Chạy diagnostic.sh |
| 2. Pull code | 3 phút | git pull tất cả service |
| 3. Rebuild | 15-20 phút | docker-compose build --no-cache |
| 4. Restart | 5 phút | docker-compose up -d |
| 5. Verify | 2 phút | curl health checks |
| **TỔNG** | **27-32 phút** | **Full recovery** |

---

## 📝 Ghi Chú Quan Trọng

1. **Mạng Docker**: Các service PHẢI kết nối qua `fepa-network` (external)
2. **Build path**: NestJS builds sang `dist/src/` không phải `dist/`
3. **Node.js**: Sử dụng `node dist/src/main.js` cho NestJS services
4. **Express**: Sử dụng `npm start` hoặc `node src/app.js`
5. **Thứ tự khởi động**: Infrastructure → Core services → Feature services

---

**Tạo lúc**: Jan 24, 2026 | **VPS IP**: 76.13.21.84
