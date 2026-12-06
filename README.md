# E-wallet Growth & Customer Analytics (SQL Server)

Dự án phân tích tăng trưởng và hành vi khách hàng của một ví điện tử, gồm activation, retention, phân khúc RFM, dịch vụ sử dụng và kiểm định A/B test. Dự án được viết bằng T-SQL trên SQL Server 2025 Express, kết hợp Python (Google Colab) để kiểm định thống kê.

> **Lưu ý về dữ liệu:** toàn bộ dữ liệu là **synthetic**, do Python sinh ra (`scripts/generate_data.py`, seed = 42). Hiệu ứng A/B được thiết kế sẵn trong dữ liệu để kiểm chứng quy trình phân tích. Kết quả trong dự án **không phản ánh hiệu quả thực tế** của bất kỳ chương trình nào.

## 1. Bài toán kinh doanh

Nhiều người dùng đăng ký ví nhưng ít người giao dịch đều đặn. Dự án trả lời các câu hỏi:

- Bao nhiêu người đăng ký thực hiện giao dịch đầu tiên, và mất bao lâu?
- Tỷ lệ người dùng quay lại sau 7 và 30 ngày là bao nhiêu?
- Nhóm khách hàng nào cần được tái tương tác?
- Dịch vụ đầu tiên ảnh hưởng thế nào đến việc dùng nhiều dịch vụ?
- Chương trình khuyến mãi có làm tăng tỷ lệ giao dịch trong 7 ngày đầu không?

## 2. Dữ liệu

Dữ liệu gồm 2 bảng, tạo bởi `scripts/generate_data.py`:

| Bảng | Số dòng | Mô tả |
|---|---|---|
| `users` | 8.000 | Mỗi người dùng một dòng: ngày đăng ký, thành phố, nhóm A/B |
| `transactions` | 28.020 | Mỗi giao dịch một dòng: thời gian, dịch vụ, số tiền, trạng thái |

**Quy tắc sinh dữ liệu chính:**

- Người dùng được chia ngẫu nhiên thành hai nhóm: `treatment` (nhận khuyến mãi) và `control` (không nhận), mỗi nhóm khoảng 50%.
- Tỷ lệ kích hoạt (có ít nhất một giao dịch): 63% với `treatment`, 55% với `control`.
- Giao dịch đầu tiên đến sau khoảng thời gian ngẫu nhiên, trung bình 3 ngày với `treatment` và 4 ngày với `control`.
- Mỗi giao dịch có 4% xác suất thất bại. Các query chỉ tính giao dịch `success`.
- Số tiền theo phân phối log-normal, trung vị khoảng 60.000 VND.

Dữ liệu không có: sự kiện xem màn hình, dữ liệu onboarding, hay thông tin người dùng thấy ưu đãi. Vì vậy, các kết luận chỉ nên hiểu trong phạm vi các bảng này.

## 3. Định nghĩa metrics

| Metric | Định nghĩa |
|---|---|
| Activation | Có ít nhất 1 giao dịch thành công |
| Time to first transaction | Số ngày từ đăng ký đến giao dịch thành công đầu tiên |
| D7 Retention | Có giao dịch thành công **đúng trong ngày thứ 7** sau đăng ký |
| D30 Retention | Có giao dịch thành công **đúng trong ngày thứ 30** sau đăng ký |
| RFM | Recency (ngày từ giao dịch gần nhất đến 31/8/2026), Frequency (số giao dịch), Monetary (tổng tiền). Chia 5 mức bằng `NTILE(5)` |
| Conversion 7 ngày | Có giao dịch thành công trong `[ngày đăng ký, ngày đăng ký + 7)` |
| Incremental lift | (tỷ lệ treatment − tỷ lệ control) / tỷ lệ control |

## 4. Kết quả chính

### 4.1 Activation và retention (Q1, Q2)

| Chỉ số | Kết quả |
|---|---|
| Tổng người dùng (đăng ký đến 31/7/2026) | 8.000 |
| Người dùng kích hoạt | 4.689 |
| Activation rate | 58,61% |
| Thời gian trung bình đến giao dịch đầu tiên | 4,28 ngày |

| Nhóm | Người dùng | D7 retention | D30 retention |
|---|---|---|---|
| Control | 4.003 | 5,77% | 3,47% |
| Treatment | 3.997 | 6,55% | 3,13% |

**Cách hiểu kết quả:**

- Activation đạt 58,61%, khớp với thiết kế (trung bình giữa 55% và 63%).
- D7 retention thấp (dưới 7%) vì định nghĩa là **đúng ngày thứ 7**, rất nghiêm ngặt. Với định nghĩa "trong vòng 7 ngày", con số sẽ cao hơn nhiều.
- Treatment có D7 cao hơn control khoảng 0,8 điểm phần trăm, nhưng khác biệt nhỏ và **chưa có ý nghĩa thống kê** (ước tính p ≈ 0,15).
- Treatment có D30 thấp hơn control khoảng 0,3 điểm phần trăm, cũng **không có ý nghĩa thống kê**. Điều này phù hợp với thiết kế: dữ liệu chỉ tạo hiệu ứng ở kích hoạt và tốc độ giao dịch đầu, không tạo hiệu ứng ở giữ chân lâu dài. Kết quả này cho thấy không nên kết luận khuyến mãi cải thiện retention dài hạn.

### 4.2 Phân khúc RFM (Q3)

| Phân khúc | Người dùng | Tổng giá trị TB (VND) | Số giao dịch TB |
|---|---|---|---|
| Champions | 1.142 | 920.800 | 11,2 |
| Loyal | 890 | 529.935 | 6,4 |
| At Risk - High Value | 495 | 658.772 | 7,1 |
| Potential | 781 | 169.948 | 2,1 |
| Hibernating | 1.381 | 183.281 | 2,4 |

- **Champions** (1.142 người) là nhóm giá trị cao nhất, chi tiêu trung bình gần 921.000 VND và giao dịch nhiều nhất.
- **At Risk - High Value** có 495 người, chiếm 10,6% người dùng có giao dịch, nhưng có giá trị trung bình gần 659.000 VND, cao hơn nhiều so với Potential và Hibernating. Đây là nhóm đáng ưu tiên tái tương tác vì đã lâu không dùng nhưng từng chi tiêu nhiều.
- **Hibernating** (1.381 người, chiếm lớn nhất) có ít giao dịch và giá trị thấp. Chi phí tái tương tác cho nhóm này nên được cân nhắc kỹ.

Tổng số người trong các phân khúc là 4.689, khớp với số người kích hoạt ở Q1.

### 4.3 Dịch vụ đầu tiên (Q4)

| Dịch vụ đầu tiên | Người dùng | Tỷ lệ đa dịch vụ |
|---|---|---|
| DONATION | 163 | 89,0% |
| MOVIE_TICKET | 299 | 87,6% |
| TRANSFER | 692 | 84,2% |
| BILL_PAY | 974 | 83,8% |
| BUS_TICKET | 230 | 83,5% |
| GROUP_FUND | 215 | 82,8% |
| QR_PAY | 915 | 81,6% |
| TOPUP | 1.201 | 80,8% |

- Người bắt đầu bằng **DONATION** hoặc **MOVIE_TICKET** có tỷ lệ dùng từ 2 dịch vụ trở lên cao nhất. Tuy nhiên hai nhóm này nhỏ (163 và 299 người), nên chênh lệch chưa đáng tin cậy.
- Người bắt đầu bằng **TOPUP** (nạp tiền) có tỷ lệ thấp nhất (80,8%) nhưng là nhóm lớn nhất (1.201 người).
- Chênh lệch giữa cao nhất và thấp nhất chỉ khoảng 8 điểm phần trăm. Các dịch vụ đầu tiên đều dẫn tới đa dịch vụ ở mức cao.

### 4.4 A/B test: conversion 7 ngày (Q5)

| Nhóm | Người dùng | Chuyển đổi | Tỷ lệ |
|---|---|---|---|
| Control | 4.003 | 1.723 | 43,04% |
| Treatment | 3.997 | 2.149 | 53,77% |

- Chênh lệch tuyệt đối: **+10,72 điểm phần trăm**
- Incremental lift: **+24,91%**
- Kiểm định hai tỷ lệ (`proportions_ztest`): z = 9,596, p-value = 8,35 × 10⁻²²
- Kết luận thống kê: khác biệt có ý nghĩa thống kê ở mức 5%.

**Cách hiểu kết quả:** lift khoảng 25% lớn hơn con số 14% (chênh lệch kích hoạt thiết kế, 63% so với 55%). Phần chênh lệch còn lại đến từ việc nhóm treatment cũng dùng sớm hơn (trung bình 3 ngày so với 4 ngày). Vì đây là dữ liệu mô phỏng, p-value nhỏ là kết quả của cách thiết kế dữ liệu, không chứng minh một chương trình thực tế hiệu quả.

## 5. Đề xuất (dựa trên quy trình, không phải phát hiện thực tế)

1. Với quy trình tương tự trên dữ liệu thật, nên chạy A/B test có thời gian xác định trước và cỡ mẫu tính trước, thay vì chỉ kiểm định sau khi có kết quả.
2. Nhóm "At Risk - High Value" là đối tượng ưu tiên cho chiến dịch tái tương tác.
3. Không nên đánh giá khuyến mãi chỉ bằng kích hoạt. Cần theo dõi retention dài hạn (D30 trở lên), vì dữ liệu này không cho thấy cải thiện ở D30.
4. Nên bổ sung dữ liệu sự kiện (onboarding, xem ưu đãi) để phân tích sâu nguyên nhân rời bỏ.

## 6. Cấu trúc project

```
ewallet-growth-analytics/
├── README.md
├── data/
│   ├── users.csv
│   └── transactions.csv
├── scripts/
│   ├── generate_data.py
│   └── ab_test.ipynb
├── sql/
│   ├── 01_schema.sql
│   ├── 02_load_data.sql
│   ├── 03_q1_activation.sql
│   ├── 04_q2_retention.sql
│   ├── 05_q3_rfm.sql
│   ├── 06_q4_first_service.sql
│   └── 07_q5_ab_conversion.sql
└── images/
```

## 7. Cách chạy lại

**Yêu cầu:** SQL Server 2019 trở lên (đã kiểm tra trên SQL Server 2025 Express), SSMS, và tài khoản Google để chạy Colab.

1. **Sinh dữ liệu (tùy chọn):** chạy `scripts/generate_data.py` trên Google Colab hoặc Python local. Dữ liệu được tái lập nhờ `random.seed(42)`. Nếu dùng dữ liệu có sẵn trong `data/`, bỏ qua bước này.
2. **Tạo database và bảng:** mở `sql/01_schema.sql` trong SSMS và chạy.
3. **Nạp dữ liệu:** mở `sql/02_load_data.sql`, sửa đường dẫn `FROM '...'` thành đường dẫn thư mục `data/` trên máy bạn, rồi chạy.
4. **Chạy các query:** chạy lần lượt `03` đến `07`.
5. **Kiểm định A/B:** mở `scripts/ab_test.ipynb` trên Colab và chạy.

**Lưu ý:** đường dẫn trong `02_load_data.sql` là đường dẫn trên máy của tác giả. Khi chạy trên máy khác, hãy đổi đường dẫn cho đúng.

## 8. Công cụ và cách kiểm chứng AI

- **Công cụ AI:** Claude, dùng để viết và giải thích query, gợi ý cấu trúc README.
- **Việc AI hỗ trợ:** viết khung query, chuyển cú pháp từ MySQL sang T-SQL, gợi ý cách kiểm định thống kê.
- **Cách kiểm chứng:**
  - Đếm số dòng sau mỗi bước nạp dữ liệu (8.000 người, 28.020 giao dịch).
  - Kiểm tra tổng người dùng của hai nhóm A/B bằng cách cộng lại (4.003 + 3.997 = 8.000).
  - Kiểm tra tổng người kích hoạt: tổng 5 phân khúc RFM (4.689) khớp với Q1.
  - Kiểm tra tổng người theo dịch vụ đầu tiên ở Q4 (4.689) khớp với Q1.
  - Đối chiếu Q5 bằng công thức tính tay: 2.149 / 3.997 ≈ 53,77%.
  - Kiểm định A/B bằng thư viện `statsmodels` độc lập với SQL.
- **Phần tự quyết định:** định nghĩa D7 và D30 (ngày đúng thứ N), cửa sổ 7 ngày cho conversion, ngưỡng và tên phân khúc RFM, cách gán nhóm At Risk.

## 9. Hạn chế

- Dữ liệu synthetic, nên không thể dùng để kết luận về hành vi người dùng thật.
- Không có dữ liệu thời gian xem ưu đãi, nên không đo được tác động theo từng người xem.
- Định nghĩa D7 và D30 dùng ngày đúng thứ N, nghiêm ngặt hơn cách đo "trong vòng N ngày" thường dùng trong sản phẩm.
- Nhóm dịch vụ đầu tiên như DONATION và MOVIE_TICKET có cỡ mẫu nhỏ, chưa đủ để kết luận chắc chắn.
- Chỉ có một kỳ đo, không phân tích theo mùa hay theo xu hướng dài hạn.
