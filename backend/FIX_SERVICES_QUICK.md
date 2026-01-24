# 🔴 NGUYÊN NHÂN & GIẢI PHÁP CHO CÁC SERVICE KHÔNG CHẠY

## 🎯 Vấn Đề

6 service không phản hồi sau khi deploy:
- Notification (3006), Blog (3004), Expense (3002)
- Budget (3003), OCR (3007), AI (3008)

---

## 🔍 Nguyên Nhân

### 1️⃣ **Dockerfile CMD sai (ĐANG SỬA)**
- **budget-service, ocr-service**: `CMD ["node", "dist/main.js"]` ❌
  - NestJS build sang `dist/src/main.js` ✓
  - Cần: `CMD ["node", "dist/src/main.js"]`

- **ai-service**: `CMD ["./entrypoint.sh"]` gọi `dist/main.js` ❌
  - Cần: gọi `dist/src/main.js` ✓

### 2️⃣ **Docker image cũ trên VPS** (CẦN BUILD LẠI)
- Code đã sửa lên GitHub, nhưng image trên VPS vẫn cũ
- Cần rebuild: `docker-compose build --no-cache`

---

## ✅ GIẢI PHÁP (3 BƯỚC)

### **Bước 1: Pull Code Mới** (2 phút)

```bash
cd /home/fepa-project

# Pull tất cả service
for dir in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    cd "$dir" && git pull && cd ..
done
```

### **Bước 2: Rebuild Docker Images** (20 phút)

```bash
# Option A: Chạy script tự động (KHUYÊN DÙNG)
bash quick-fix.sh

# Option B: Rebuild thủ công
for service in notification-service blog-service expense-service budget-service ocr-service ai-service; do
    cd "$service"
    docker-compose build --no-cache
    docker-compose up -d
    cd ..
done
```

### **Bước 3: Verify** (2 phút)

```bash
# Kiểm tra tất cả service
bash diagnostic.sh

# Hoặc kiểm tra thủ công
curl http://localhost:3006/health  # Notification
curl http://localhost:3004/health  # Blog
curl http://localhost:3002/health  # Expense
curl http://localhost:3003/health  # Budget
curl http://localhost:3007/health  # OCR
curl http://localhost:3008/health  # AI
```

---

## 📋 Chi Tiết Các Commit Fix

| Service | Commit | Fix |
|---------|--------|-----|
| ai-service | f000347 | entrypoint.sh: dist/main.js → dist/src/main.js |
| budget-service | 176043d | Dockerfile: dist/main.js → dist/src/main.js |
| ocr-service | a664bab | Dockerfile: dist/main.js → dist/src/main.js |

---

## 🚀 Quick Command (Toàn Bộ)

```bash
cd /home/fepa-project && \
git pull && \
for dir in */; do cd "$dir" && git pull && cd .. ; done && \
for service in notification-service blog-service expense-service budget-service ocr-service ai-service; do \
    cd "$service" && docker-compose build --no-cache && docker-compose up -d && cd .. ; \
done && \
sleep 15 && \
bash diagnostic.sh
```

---

## 🆘 Nếu Vẫn Lỗi

```bash
# Xem logs của service
docker logs -f <service-name>

# Ví dụ:
docker logs -f expense-service
docker logs -f blog-service

# Xóa container và rebuild
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

---

## 📞 Kiểm Tra VPS

```bash
# SSH vào VPS
ssh root@76.13.21.84

# Kiểm tra docker
docker ps
docker ps -a

# Kiểm tra disk
df -h

# Kiểm tra network
docker network ls
```

---

**Commit History**:
- ✅ ai-service: f000347 (Jan 24, 2026)
- ✅ budget-service: 176043d (Jan 24, 2026)
- ✅ ocr-service: a664bab (Jan 24, 2026)

**Thời gian dự kiến**: 25-30 phút từ khi pull code đến khi verify xong.

---

**Cần hỗ trợ thêm?**
- Xem `TROUBLESHOOTING_GUIDE.md` cho chi tiết
- Xem `diagnostic.sh` để chẩn đoán vấn đề
- Xem `quick-fix.sh` để tự động khắc phục
