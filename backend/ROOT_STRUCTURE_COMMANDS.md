# 🔴 LỆNH KHẮC PHỤC CHO VPS - ROOT STRUCTURE

## 📍 Cấu Trúc Của Bạn

```
/root/ (hoặc root directory)
├── deployment/
├── notification-service/
├── blog-service/
├── expense-service/
├── budget-service/
├── ocr-service/
├── ai-service/
└── (các service khác)
```

---

## ⚡ GIẢI PHÁP NHANH

### **Cách 1: Dùng Script Tự Động (KHUYÊN)**

```bash
cd /root
bash root-fix.sh
```

Script sẽ:
- ✓ Tự động tìm deployment folder
- ✓ Kiểm tra network
- ✓ Khởi động infrastructure
- ✓ Pull code mới
- ✓ Rebuild tất cả services
- ✓ Health check

---

### **Cách 2: Chạy Commands Thủ Công**

#### BƯỚC 1: Điều hướng tới root

```bash
cd /root  # hoặc pwd của bạn
```

#### BƯỚC 2: Khởi Động Infrastructure

```bash
cd deployment
docker-compose pull
docker-compose up -d
sleep 25
cd ..
```

**Kiểm tra**:
```bash
docker ps | grep -E "mongodb|postgres|rabbitmq"
```

#### BƯỚC 3: Pull Code Mới

```bash
for dir in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    echo "Pulling $dir..."
    cd "$dir" && git pull && cd ..
done
```

#### BƯỚC 4: Rebuild Services (20 phút)

**Chạy từng service một, ĐỢI XONGmới chạy tiếp:**

```bash
# Notification
cd notification-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done. Waiting..."
sleep 3

# Blog
cd blog-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done. Waiting..."
sleep 3

# Expense
cd expense-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done. Waiting..."
sleep 3

# Budget
cd budget-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done. Waiting..."
sleep 3

# OCR
cd ocr-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done. Waiting..."
sleep 3

# AI
cd ai-service
docker-compose build --no-cache
docker-compose up -d
cd ..
echo "✓ Done!"

sleep 20
```

#### BƯỚC 5: Verify

```bash
# Xem containers
docker ps | grep -E "notification|blog|expense|budget|ocr|ai"

# Health check
echo "=== HEALTH CHECK ==="
curl -s http://localhost:3006/health && echo "✓ Notification" || echo "✗ Notification"
curl -s http://localhost:3004/health && echo "✓ Blog" || echo "✗ Blog"
curl -s http://localhost:3002/health && echo "✓ Expense" || echo "✗ Expense"
curl -s http://localhost:3003/health && echo "✓ Budget" || echo "✗ Budget"
curl -s http://localhost:3007/health && echo "✓ OCR" || echo "✗ OCR"
curl -s http://localhost:3008/health && echo "✓ AI" || echo "✗ AI"
```

---

## 🆘 Nếu Vẫn Lỗi

### Kiểm Tra Logs

```bash
# Xem 20 dòng cuối cùng của log
docker logs --tail 20 notification-service
docker logs --tail 20 blog-service
docker logs --tail 20 expense-service
docker logs --tail 20 budget-service
docker logs --tail 20 ocr-service
docker logs --tail 20 ai-service
```

### Xem Chi Tiết Logs (Realtime)

```bash
docker logs -f notification-service
# Ctrl+C để thoát
```

### Kiểm Tra Containers

```bash
# Xem tất cả containers (running + stopped)
docker ps -a

# Xem containers bắt đầu
docker ps -a | grep -E "notification|blog|expense|budget|ocr|ai"
```

### Nếu Port Bị Chiếm

```bash
# Tìm process dùng port
netstat -tulpn | grep 3006

# Hoặc kill docker
docker-compose -f deployment/docker-compose.yml down
```

### Nếu Database Error

```bash
# Kiểm tra MongoDB
docker exec fepa-mongodb mongosh --eval "db.adminCommand('ping')"

# Kiểm tra PostgreSQL
docker exec fepa-postgres psql -U fepa -d fepa -c "SELECT 1;"

# Kiểm tra RabbitMQ
docker exec fepa-rabbitmq rabbitmq-diagnostics -q ping
```

---

## 📊 Tìm Đường Dẫn Đúng

Nếu không biết root directory của mình ở đâu:

```bash
# Xem đường dẫn hiện tại
pwd

# Xem cấu trúc thư mục
ls -la

# Tìm deployment folder
find / -name "deployment" -type d 2>/dev/null
```

---

## ✅ All-in-One Command

Nếu muốn chạy hết 1 lần (nhưng không khuyên):

```bash
cd /root && \
cd deployment && docker-compose pull && docker-compose up -d && sleep 25 && cd .. && \
for d in notification-service blog-service expense-service budget-service ocr-service ai-service; do \
    cd "$d" && git pull && docker-compose build --no-cache && docker-compose up -d && cd .. && sleep 3 ; \
done && \
sleep 20 && \
echo "=== HEALTH CHECK ===" && \
for port in 3006 3004 3002 3003 3007 3008; do \
    curl -s -o /dev/null -w "Port $port: %{http_code}\n" http://localhost:$port/health ; \
done
```

---

## 🎯 Kết Quả Mong Đợi

```bash
✓ notification-service (3006) - HTTP 200/404
✓ blog-service (3004) - HTTP 200/404
✓ expense-service (3002) - HTTP 200/404
✓ budget-service (3003) - HTTP 200/404
✓ ocr-service (3007) - HTTP 200/404
✓ ai-service (3008) - HTTP 200/404
```

---

## 📝 Tương Ứng với Folder Names

Nếu folder names khác (ví dụ: `notification`, `blog` thay vì `notification-service`):

Hãy sửa lệnh thành:
```bash
for dir in notification blog expense budget ocr ai; do
    cd "$dir" && git pull && cd ..
done
```

---

**Thời gian**: ~35 phút

**Hỗ trợ**: Check logs nếu vẫn lỗi
