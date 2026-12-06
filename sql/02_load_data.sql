-- 02_load_data.sql
-- Nạp dữ liệu CSV vào bảng users và transactions.
-- Chạy lại nhiều lần đều được: xóa dữ liệu cũ trước khi nạp.
-- Yêu cầu: đã chạy 01_schema.sql.

USE ewallet_analytics;
GO

-- Xóa dữ liệu cũ: transactions trước vì nó tham chiếu users
DELETE FROM transactions;
DELETE FROM users;
GO

-- Nạp users trước
BULK INSERT users
FROM 'C:\Users\lethi\Downloads\Career\Momo\data\users.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

-- Nạp transactions sau
BULK INSERT transactions
FROM 'C:\Users\lethi\Downloads\Career\Momo\data\transactions.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

-- Kiểm tra số dòng
SELECT COUNT(*) AS n_users FROM users;
SELECT COUNT(*) AS n_txn FROM transactions;
GO