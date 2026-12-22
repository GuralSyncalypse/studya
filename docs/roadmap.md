# Hướng phát triển Studya

Studya ưu tiên ôn tập cá nhân, hoạt động offline và không yêu cầu tài khoản. P1 và P2 dưới đây là các đề xuất, chưa ấn định phiên bản phát hành.

## P0 — Đã triển khai

- [x] Tự lưu một lượt đang làm cho mỗi bộ đề, kể cả thứ tự đã đảo và lựa chọn của người học.
- [x] Khôi phục bài thi theo thời hạn ban đầu và chấm bài quá hạn khi mở lại.
- [x] Chuyển nhanh giữa các câu bằng bảng điều hướng.
- [x] Đánh dấu câu phân vân trong lượt làm bài.
- [x] Xem lại toàn bộ bài thi sau khi nộp, gồm lựa chọn, đáp án đúng và lời giải.

Xem [hướng dẫn sử dụng](../README.md#chức-năng) để biết cách dùng các tính năng hiện có.

## P1 — Ưu tiên tiếp theo

Nên bắt đầu với **lịch sử thi thử**. Dữ liệu từng lượt là cơ sở để thống kê tiến bộ và gợi ý câu cần ôn về sau.

| Tính năng | Phạm vi đề xuất |
| --- | --- |
| Lịch sử thi thử | Lưu ngày thi, thời lượng, điểm, số câu đúng, sai và bỏ trống. Cho phép mở lại bài đã nộp theo từng bộ đề, kể cả sau khi đóng app. |
| Thống kê học tập | Hiển thị tỷ lệ đúng theo bài, số lượt đã làm và biểu đồ điểm theo thời gian. Tách kết quả thi thử khỏi lượt luyện lại câu sai. |
| Câu hỏi yêu thích | Lưu câu cần ghi nhớ qua nhiều lượt và tạo lượt ôn từ danh sách này. Cờ phân vân hiện chỉ dùng trong một lượt. |
| Tùy chỉnh số câu | Cho nhập số nguyên từ 1 đến số câu có trong bộ lọc. Giữ các lựa chọn nhanh 10, 20, 30 và tất cả. |
| Giao diện tối | Cho chọn sáng, tối hoặc theo hệ thống. Kiểm tra độ tương phản của đáp án, cờ phân vân và đồng hồ đếm ngược. |
| Sao lưu và khôi phục | Xuất bộ đề, tiến độ, lịch sử và câu yêu thích ra tệp để chuyển thiết bị. Kiểm tra tệp và báo dữ liệu trùng trước khi nhập. |
| Đặt lại tiến độ | Chọn từng bộ đề, hiển thị rõ dữ liệu sẽ xóa và yêu cầu xác nhận. Giữ nguyên bộ đề và dữ liệu của các đề khác. |
| Cập nhật bộ đề | Cho phép nhập phiên bản mới và giữ tiến độ của câu không đổi. Báo trước các câu thêm, xóa hoặc thay đổi đáp án. |

### Dữ liệu cần chuẩn bị cho P1

- **Nhận diện bộ đề.** Hiện khóa tiến độ phụ thuộc nội dung, kể cả lời giải. Cân nhắc thêm mã bộ đề ổn định và phiên bản, đồng thời hỗ trợ JSON cũ để tránh mất liên kết với tiến độ đã lưu.
- **Lưu lịch sử.** Giữ thứ tự câu, thứ tự lựa chọn, đáp án đúng và lựa chọn của người học tại thời điểm nộp. Việc sửa bộ đề sau này không được làm thay đổi kết quả cũ.
- **Dung lượng lưu trữ.** Đo thời gian tải và dung lượng với nhiều bộ đề, nhiều lượt thi. Cân nhắc SQLite qua Drift nếu việc truy vấn lịch sử vượt khả năng lưu trữ hiện tại bằng SharedPreferences.

## P2 — Mở rộng dài hạn

| Tính năng | Phạm vi đề xuất |
| --- | --- |
| Ôn tập ngắt quãng | Lên lịch ôn từng câu theo kết quả trước đó và hiển thị số câu đến hạn hôm nay. |
| Lượt ôn cá nhân hóa | Ưu tiên câu thường sai hoặc lâu chưa ôn, cho phép giới hạn theo bài và số câu. |
| Thẻ ghi nhớ | Hiện câu hỏi ở mặt trước, đáp án và lời giải ở mặt sau. Cho người học tự đánh giá mức độ ghi nhớ. |
| Soạn đề trong app | Thêm, sửa, xóa câu hỏi, kiểm tra đáp án đơn hoặc nhiều lựa chọn và xuất lại JSON. |
| Hình ảnh trong câu hỏi | Hỗ trợ hình minh họa có thể phóng to, lưu cùng bộ đề để xem offline và chuyển thiết bị. |
| Nhập Excel hoặc CSV | Cung cấp tệp mẫu, xem trước nội dung và báo lỗi theo dòng trước khi nhập. |
| Nhắc lịch học | Cho chọn ngày, giờ và bật hoặc tắt thông báo cục bộ trên thiết bị. |

## Trước khi phát hành công khai

- [ ] Chốt định danh ứng dụng Android và iOS trước khi phân phối.
- [ ] Cấu hình ký bản phát hành Android bằng khóa riêng và kiểm tra gói phát hành.
- [ ] Kiểm tra tương thích khi nâng Android Gradle Plugin và Kotlin Gradle Plugin.
- [ ] Chạy `flutter analyze`, `flutter test` và build bản phát hành trên từng nền tảng. iOS cần macOS và Xcode.
- [ ] Thử trên thiết bị thật với thư viện trống, đề lớn, câu nhiều đáp án, đảo thứ tự, đóng app giữa lượt và mở lại sau hạn thi.
- [ ] Kiểm tra nâng cấp từ bản cũ vẫn giữ bộ đề và tiến độ. Gắn thẻ Git cho bản đã xác minh.
