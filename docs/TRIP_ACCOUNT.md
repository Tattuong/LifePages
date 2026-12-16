# Tài khoản LifePages trên Trip

Ứng dụng gọi `https://trip-api.blwsmartware.net/api/v1`. Mã mặc định là `com.LifePagesMNG.LifePages`, cùng cách viết hoa với Android application ID. Trên [Trip Admin](https://trip.blwsmartware.net), kiểm tra mã này trước khi thêm game. Nếu dùng một mã đã có, truyền đúng mã đó khi build bằng `--dart-define=GAME_CODE=...`. Mã cũng xác định vùng lưu phiên và hàng đợi mua hàng trên máy, nên giữ ổn định sau khi phát hành.

## Chuẩn bị trên Trip

1. Bật game LifePages với mã trùng khớp. Tránh tạo game thứ hai nếu game hiện tại đang tắt.
2. Khai báo các ID trong [danh sách Google Play](../iap_config/GOOGLE_PLAY_PRODUCTS.md) gồm `lp_pack_1` đến `lp_pack_10`, `lp_remove_ads` và `lp_pro`. Dùng giá và tiền tệ đã duyệt cho từng gói. Ứng dụng tiếp tục hiển thị giá do cửa hàng cung cấp.
3. Kiểm tra danh sách gói đang bật bằng lệnh đọc sau.

```sh
curl -fsS 'https://trip-api.blwsmartware.net/api/v1/games/com.LifePagesMNG.LifePages/packs'
```

Nếu máy chủ trả `Game not found`, kiểm tra lại mã và môi trường Trip. Việc đăng nhập có thể thành công khi chưa cấu hình game, nhưng lưu tiến độ và ghi nhận giao dịch cần game hợp lệ. Biên lai dừng ở gói đầu tiên chưa được cấu hình. Sau khi cấu hình, chọn **Account → Retry sync**.

## Hành vi kiểm thử

- Mở **My Wishes → Sign in** hoặc **More → Sign in**. Người dùng cũng có thể tiếp tục mà không đăng nhập.
- Mỗi lần đầu chuyển một điều ước sang Done, tăng một level và một điểm. Khởi đầu từ level 1 và 0 điểm. Khi đã đăng nhập, ứng dụng tự gửi tiến độ một lần cho lần chuyển này. Mở lại kỷ niệm không gửi thêm.
- Chọn biểu tượng đám mây trên trang kế hoạch hoặc **Account → Save progress** để lưu thủ công. API chỉ nhận mã game, level, điểm và metadata.unlockedLevel. Tiến độ lấy về chỉ tăng. Nội dung điều ước, ảnh, coin và các món đã mở khóa vẫn lưu trên thiết bị.
- Giao dịch thật khi chưa đăng nhập được giữ lại cho tài khoản đăng nhập kế tiếp. Các lần thử lại gắn với tài khoản đã nhận giao dịch. Dùng tài khoản thử nghiệm của cửa hàng khi kiểm tra mua hàng. Ghi lịch sử qua Trip không thay thế việc máy chủ xác minh biên lai với cửa hàng.
- Chạy `flutter analyze` và `flutter test`. Các bài kiểm thử tài khoản dùng HTTP giả lập và không ghi vào Trip.

## Daily Stars

Mở **More → Referral code** hoặc **Home → Daily Stars**. Sau khi đăng nhập và tải được dữ liệu, người dùng thấy mã cá nhân ngay. Nhập mã một lần trong 24 giờ kể từ lúc tạo tài khoản, kể cả khi đã điểm danh. Điểm danh lần đầu để mở sao chép và chia sẻ mã cá nhân. Với quy tắc mặc định mới, khi B nhập mã A, cả hai nhận 20 Star ngay. Khi B đủ ba ngày điểm danh khác nhau, A nhận thêm 80 Star, B thêm 30 Star. Tính cả lần điểm danh trước khi nhập mã. Các lượt mời đã ghi nhận theo quy tắc cũ tiếp tục hưởng thưởng một đợt.

Triển khai API và migration theo `game-platform-api/docs/lifepages-rewards.md` trước khi phát hành ứng dụng. Trong Admin → Daily Stars, bật chương trình cho đúng mã GAME_CODE. Mặc định LifePages dùng com.LifePagesMNG.LifePages. Star và mã giới thiệu thuộc từng cặp tài khoản và app. Coin dùng trong Shop được lưu riêng trên thiết bị. Đánh giá Google Play là tùy chọn và không nhận thưởng.

Ảnh [More](more-header.png), [mã giới thiệu sau lần điểm danh đầu tiên](referral-code-example.png) và [tiến độ sau khi nhập mã](referral-progress.png) dùng dữ liệu kiểm thử. Mã trong ảnh không dùng được trên Trip. Nếu server vẫn dùng phiên bản cũ, ứng dụng tiếp tục áp dụng điều kiện nhập mã trước khi điểm danh.

Bản debug dùng ID quảng cáo thử nghiệm của Google. Với bản phát hành, đặt App ID thật trong `android/app/src/main/AndroidManifest.xml` hoặc `ios/Runner/Info.plist` và giá trị tương ứng trong `lib/core/constants/ad_constants.dart`. Truyền mã đơn vị quảng cáo thưởng của đúng nền tảng qua `--dart-define=ANDROID_REWARDED_ID=...` hoặc `--dart-define=IOS_REWARDED_ID=...`. Khi chưa cấu hình, bản phát hành ẩn nút xem video. Kiểm tra cấu hình quyền riêng tư và sự đồng ý quảng cáo trước khi cung cấp quảng cáo thật.

Chỉ callback nhận thưởng của SDK mới cộng 5 coin. Tối đa 3 lượt trên một thiết bị mỗi ngày theo giờ Việt Nam. Giới hạn cục bộ không được dùng để xác định quyền lợi bên ngoài ứng dụng. Coin không đổi sang Star. Người dùng đã bật Remove Ads không thấy mục xem quảng cáo.
