# Vị Vàng AI — Trợ lý Ẩm thực & Pha chế theo Tỷ lệ vàng Vị giác

Ứng dụng **Flutter Android** tích hợp **Gemini API** giúp sáng tạo công thức **món ăn và thức uống toàn thế giới** theo chuẩn **Tỷ lệ vàng của vị giác** (*Ngọt · Mặn · Chua · Đắng · Umami · Cay/Thơm/Hương*), kèm **giọng nói STT/TTS** và **Live Voice rảnh tay 2 chiều**.

## Tải file APK cài đặt (Android 7.0+)

Tải bản mới nhất tại mục **[Releases](../../releases/latest)** → chọn **`ViVangAI-release.apk`**.

1. Mở file `.apk` vừa tải trên điện thoại Android.
2. Cho phép cài đặt từ nguồn không xác định (trình duyệt / Trình quản lý tệp) nếu được hỏi.
3. Mở **Vị Vàng AI** → vào tab **Sổ tay** → dán **Gemini API Key** (lấy tại [Google AI Studio](https://aistudio.google.com/apikey)) → bấm **Kiểm tra** và **Lưu cài đặt**.

> **Lưu ý bảo mật:** API Key chỉ lưu cục bộ trên điện thoại cá nhân của bạn (`SharedPreferences`), không gửi qua máy chủ trung gian và không nhúng sẵn trong mã nguồn hay file APK.

## Tính năng chính

- **Tạo Công Thức Chuẩn Tỷ Lệ Vàng** (`gemini-4-hydrogen` mặc định; có thể đổi sang `gemini-4-neon`, `gemini-4-carbon`, `gemini-3.5-flash-lite`, `gemini-3.1-flash-lite`)
  - Chuyển nhanh giữa **Món ăn** và **Thức uống** bao phủ mọi nền ẩm thực thế giới.
  - Tinh chỉnh **6 trục vị giác** (Ngọt, Mặn, Chua, Đắng, Umami/Hậu vị, Cay/Thơm/Hương), phong cách chế biến & khẩu phần.
  - Hiển thị **công thức tỷ lệ gốc**, giải thích khoa học vị giác, **biểu đồ radar 6 trục**, tự động **quy đổi định lượng `g/ml` theo số phần/ly**, mẹo đầu bếp và hướng dẫn *cứu món nếu lỡ lệch vị*.
  - Kèm **4 công thức mẫu chuẩn tỷ lệ vàng** xem & chia khẩu phần offline ngay khi mở app.
- **Bếp Trưởng AI (Chat + Voice)**
  - Trò chuyện nhiều lượt qua Interactions API (`previous_interaction_id`).
  - Nói câu hỏi bằng **STT** (`gemini-transcribe-1`) và nghe đọc câu trả lời bằng **TTS** (`gemini-3.8-flash-lite-tts` / `gemini-3.8-flash-tts`).
- **Live Bếp Trưởng (Rảnh tay thời gian thực)**
  - Kết nối trực tiếp **`gemini-4-live`** qua WebSocket 2 chiều (`BidiGenerateContent`, `v1beta`), phụ đề trực tiếp và hỗ trợ gắn ngữ cảnh công thức đang mở.
- **Sổ Tay offline**
  - Lưu, lọc (Tất cả / Món ăn / Thức uống) và quản lý công thức yêu thích ngay trên máy.

## Tự build từ mã nguồn

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

File đầu ra nằm tại `build/app/outputs/flutter-apk/app-release.apk`. Repository cũng đã kèm workflow `.github/workflows/build-apk.yml` tự động build APK mỗi khi push lên nhánh `main`.
