# Studya — Ôn trắc nghiệm cá nhân

Ứng dụng Flutter tiếng Việt, giao diện Material 3, dùng offline trên Android/iOS.

Logo tại `assets/logo_mobile.jpg` hiển thị ở trang chủ và được dùng làm icon Android và iOS. Ảnh nguồn 206 × 206 nên icon lớn có thể hơi mờ.

## Chạy app

Dự án đã được kiểm thử với Flutter 3.50.3 và Dart 3.14.3. Mở terminal tại thư mục chứa `pubspec.yaml` và chạy các lệnh sau.

```powershell
flutter pub get
flutter run
```

Chọn điện thoại hoặc máy ảo trong IDE trước khi chạy. Trên Windows, nếu Flutter báo thiếu symlink support, bật Developer Mode trong Settings > System > For developers.

## Chức năng

- Bộ đề An toàn mạng máy tính: 101 câu, 6 bài, có sẵn trong assets/bo_de.json.
- Chọn bài, 10/20/30 hoặc tất cả câu; bật/tắt đảo thứ tự.
- Chạm toàn bộ thẻ đáp án để chọn, kiểm tra rồi xem giải thích. Đáp án bị khóa sau khi chấm.
- Tổng kết điểm và làm lại các câu sai của lượt vừa hoàn thành.
- Lưu câu đã luyện và câu sai trên thiết bị bằng shared_preferences, riêng theo nội dung bộ đề. Trả lời đúng sẽ bỏ câu khỏi danh sách cần ôn.
- Nhập file JSON qua nút ở góc trên trang chủ. App kiểm tra cấu trúc trước khi thay bộ đề; bộ đề đã nhập được giữ khi mở lại app.
- Hỏi trước khi rời lượt đang làm. Các câu đã trả lời vẫn lưu; vị trí lượt đang làm không được khôi phục sau khi đóng app.

JSON cùng định dạng với app Python: version: 1, title, questions; mỗi câu có id, chapter, text, options (A–D), answer, explanation. Xem assets/bo_de.json. Để cập nhật đề mặc định, thay asset này rồi build lại app; nếu đã nhập một bộ đề khác, app tiếp tục dùng bộ đề đã nhập.

## Kiểm tra và build

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

APK: build/app/outputs/flutter-apk/app-debug.apk. Build iOS cần macOS và Xcode.
