# 📊 TÓMLẮC: Vấn Đề & Giải Pháp Các Service Không Chạy Được

## 🔴 VẤN ĐỀ BẠN GẶP PHẢI

```
❌ Notification Service (port 3006) - NOT RESPONDING
❌ Blog Service (port 3004) - NOT RESPONDING
❌ Expense Service (port 3002) - NOT RESPONDING
❌ Budget Service (port 3003) - NOT RESPONDING
❌ OCR Service (port 3007) - NOT RESPONDING
❌ AI Service (port 3008) - NOT RESPONDING
```

---

## 🔍 NGUYÊN NHÂN GỐC

### Lỗi #1: NestJS Build Path Sai ⚠️

**Các service dùng NestJS** compile TypeScript sang:
```
dist/src/main.js  ✓ (ĐÚNG)
```

**Nhưng Dockerfile chạy**:
```
dist/main.js  ✗ (SAI)
```

**Services bị lỗi này**:
- budget-service
- ocr-service
- expense-service (có thể)

---

### Lỗi #2: AI Service Entrypoint Sai ⚠️

**Dockerfile**:
```dockerfile
CMD ["./entrypoint.sh"]  # ✓ Đúng
```

**Nhưng entrypoint.sh chạy**:
```bash
exec node dist/main.js  ✗ (SAI)
```

**Đúng phải là**:
```bash
exec node dist/src/main.js  ✓
```

---

### Lỗi #3: Docker Image Cũ 🖼️

- Code trong GitHub **đã được sửa** ✓
- Nhưng **Docker image trên VPS chưa rebuild** ✗
- Docker vẫn chạy phiên bản cũ

---

## ✅ GIẢI PHÁP (3 BƯỚC - 30 PHÚT)

### **BƯỚC 1**: Pull Code Mới (2 min)

```bash
cd /home/fepa-project

for dir in notification-service blog-service expense-service \
           budget-service ocr-service ai-service; do
    cd "$dir" && git pull && cd ..
done
```

**Kết quả**: Có 3 file được sửa
```
✓ ai-service/entrypoint.sh (dist/main.js → dist/src/main.js)
✓ budget-service/Dockerfile (dist/main.js → dist/src/main.js)  
✓ ocr-service/Dockerfile (dist/main.js → dist/src/main.js)
```

---

### **BƯỚC 2**: Rebuild Docker Images (20 min)

**Cách 1: Chạy script tự động (KHUYÊN DÙNG)**
```bash
bash quick-fix.sh
```

**Cách 2: Rebuild thủ công**
```bash
for service in notification-service blog-service expense-service \
               budget-service ocr-service ai-service; do
    cd "$service"
    docker-compose build --no-cache
    docker-compose up -d
    cd ..
done
```

---

### **BƯỚC 3**: Verify Services (2 min)

```bash
# Cách 1: Chạy diagnostic script
bash diagnostic.sh

# Cách 2: Kiểm tra thủ công
curl http://localhost:3006/health  # Notification
curl http://localhost:3004/health  # Blog
curl http://localhost:3002/health  # Expense
curl http://localhost:3003/health  # Budget
curl http://localhost:3007/health  # OCR
curl http://localhost:3008/health  # AI
```

**Kết quả mong đợi**: HTTP 200 hoặc 404 (không phải Connection refused)

---

## 🎯 COMMIT ĐÃ PUSH (Jan 24, 2026)

| Service | Hash | File | Fix |
|---------|------|------|-----|
| ai-service | f000347 | entrypoint.sh | dist/main.js → dist/src/main.js |
| budget-service | 176043d | Dockerfile | dist/main.js → dist/src/main.js |
| ocr-service | a664bab | Dockerfile | dist/main.js → dist/src/main.js |

✅ Code đã lên GitHub, chỉ cần pull + rebuild trên VPS

---

## 📁 TẬP TIN HỖ TRỢ ĐÃ TẠO

```
📄 FIX_SERVICES_QUICK.md       → Hướng dẫn nhanh (5 phút đọc)
📄 TROUBLESHOOTING_GUIDE.md    → Hướng dẫn chi tiết + troubleshooting
🔨 quick-fix.sh               → Script tự động khắc phục
🔍 diagnostic.sh              → Script chẩn đoán vấn đề
🛠️  rebuild-services.sh        → Script rebuild tất cả service
```

---

## 🚀 ONE-LINER (Làm Hết Một Lần)

```bash
cd /home/fepa-project && \
echo "=== Pulling ===" && \
for d in */; do cd "$d" && git pull && cd ..; done && \
echo "=== Rebuilding ===" && \
bash quick-fix.sh && \
echo "=== Done ===" && \
bash diagnostic.sh
```

---

## ⏰ TIMELINE

| Bước | Thời Gian | Chi Tiết |
|------|-----------|---------|
| 1. Pull code | 2 min | git pull all services |
| 2. Rebuild | 20 min | docker-compose build --no-cache |
| 3. Restart | 3 min | docker-compose up -d |
| 4. Verify | 2 min | curl health checks + diagnostic.sh |
| **TỔNG** | **27 min** | **Full recovery** |

---

## ❓ NẾUP CÒN CÓ VẤN ĐỀ

```bash
# Xem logs của service
docker logs -f <service-name>

# Ví dụ:
docker logs -f budget-service
docker logs -f ai-service

# Nếu vẫn lỗi, xóa container cũ
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

---

## 📊 KIỂM TRA TOÀN HỆ THỐNG

```bash
# Chạy diagnostic script
bash diagnostic.sh

# Script này sẽ báo cáo:
✓ Docker daemon status
✓ Network fepa-network
✓ Infrastructure (MongoDB, PostgreSQL, RabbitMQ)
✓ Tất cả 11 microservices
✓ Health checks
✓ Database connectivity
✓ System resources (disk, RAM)
```

---

## 🎓 NGUYÊN LÝ PHÍA SAU

### Tại Sao NestJS Build Sang dist/src/?

NestJS sử dụng `tsconfig.json` với:
```json
{
  "compilerOptions": {
    "outDir": "./dist",
    "rootDir": "./src"
  }
}
```

Output structure:
```
dist/
├── src/
│   ├── main.js      ✓ Entry point
│   ├── app.module.js
│   └── ...
└── ...
```

Vì vậy CMD phải là:
```dockerfile
CMD ["node", "dist/src/main.js"]  # ĐÚNG
CMD ["node", "dist/main.js"]      # SAI - File không tồn tại
```

---

## ✨ TÓMLẮC

| Vấn Đề | Nguyên Nhân | Giải Pháp |
|--------|-----------|----------|
| Services không chạy | Dockerfile CMD path sai | Sửa Dockerfile + rebuild |
| Docker image cũ | Chưa rebuild sau sửa code | docker-compose build --no-cache |
| Lỗi "Cannot find module" | dist/main.js vs dist/src/main.js | Sửa CMD path |

---

## 🎯 HÀNH ĐỘNG TIẾP THEO

```
1️⃣  Chạy: bash quick-fix.sh (20 phút)
   ↓
2️⃣  Chạy: bash diagnostic.sh (2 phút)
   ↓
3️⃣  Kiểm tra: curl http://localhost:3000/health
   ↓
4️⃣  ✅ XONG!
```

---

**Cập nhật**: Jan 24, 2026 | **VPS**: 76.13.21.84
**Commit**: 2016536 (Add troubleshooting scripts)
