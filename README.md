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

- Thư viện trống khi cài mới. Chép file JSON vào thiết bị và chọn **Nhập bộ đề JSON**. Các bộ đề không được đóng gói trong app.
- Chọn bài và 10, 20, 30 hoặc tất cả câu. Có thể đảo câu hỏi và đảo đáp án độc lập. Thứ tự đáp án giữ nguyên trong một lượt.
- Chọn **Thi thử**, nhập thời gian từ 1 đến 1440 phút rồi bắt đầu. Dùng hai nút mũi tên để bỏ qua hoặc sửa câu. Đồng hồ vẫn tính khi chuyển ứng dụng.
- Thi thử chỉ chấm và lưu tiến độ khi nộp bài hoặc hết giờ. Câu bỏ trống được tính là sai. Bạn có thể luyện lại các câu sai ở chế độ ôn tập. Chọn **Xem lại toàn bộ bài thi** để đối chiếu từng câu, lựa chọn của bạn, đáp án và lời giải.
- Chạm toàn bộ thẻ đáp án để chọn, kiểm tra rồi xem giải thích. Đáp án bị khóa sau khi chấm.
- Tổng kết điểm và làm lại các câu sai của lượt vừa hoàn thành.
- Lưu câu đã luyện và câu sai trên thiết bị bằng shared_preferences, riêng theo nội dung bộ đề. Trả lời đúng sẽ bỏ câu khỏi danh sách cần ôn.
- Chạm **Đổi bộ đề** trên trang chủ để mở thư viện, chọn đề hoặc nhập thêm file JSON. App ghi nhớ đề đang dùng, giữ tiến độ riêng và không tạo bản sao khi nhập lại cùng nội dung câu hỏi.
- Bạn có thể gỡ mọi bộ đề sau khi xác nhận. Tiến độ được giữ nếu nhập lại cùng nội dung.
- App tự lưu một lượt đang làm cho mỗi bộ đề, gồm thứ tự câu và đáp án, vị trí, lựa chọn, câu đã chấm và cờ phân vân. Bắt đầu lượt mới cần xác nhận nếu có lượt dở.
- Chạm biểu tượng lá cờ để đánh dấu câu phân vân. Biểu tượng lưới mở danh sách câu hỏi để chuyển nhanh giữa các câu. Khi ôn tập, câu đã chấm vẫn bị khóa.
- Chọn **Tiếp tục ôn tập** trên trang chủ để trở lại lượt ôn. Khi rời bài thi, chọn **Lưu và thoát** để làm tiếp hoặc **Hủy bài thi** để bỏ lượt. Thời hạn thi không thay đổi.
- Khi mở lại app, bài thi dở của bộ đề đang dùng tự mở. Nếu đã hết giờ, app chấm ngay các lựa chọn đã lưu. Với bộ đề khác, chọn lại đề và nhấn **Tiếp tục thi thử**.

Cấu trúc bộ đề JSON gồm version: 1, title, questions; mỗi câu có id, chapter, text, options (A–D), answer, explanation. Xem ví dụ trong `assets/bo_de_02.json` (IoT, 240 câu, 18 nhóm CLO).

Trường `answer` nhận một chữ cái như `"B"` hoặc một danh sách như `["A", "C"]`. Chỉ dùng A–D, không để trống hoặc lặp đáp án. Một bộ đề có thể kết hợp cả hai kiểu câu hỏi.

Với câu có nhiều đáp án đúng, chạm lại một lựa chọn để bỏ chọn. Mỗi câu được tính một điểm khi chọn đủ và không chọn thừa, bất kể thứ tự.

## Hướng phát triển

Xem [lộ trình Studya](docs/roadmap.md) để theo dõi các tính năng đã hoàn thành, đề xuất P1 và P2 cùng danh sách kiểm tra trước khi phát hành.

## Kiểm tra và build

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

APK: build/app/outputs/flutter-apk/app-debug.apk. Build iOS cần macOS và Xcode.
