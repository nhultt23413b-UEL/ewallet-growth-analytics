-- 01_schema.sql
-- Tạo database và bảng cho dự án E-wallet Growth Analytics.
-- Chạy lại nhiều lần đều được: nếu đã tồn tại sẽ xóa và tạo mới.

USE master;
GO

IF DB_ID('ewallet_analytics') IS NULL
    CREATE DATABASE ewallet_analytics;
GO

USE ewallet_analytics;
GO

-- Xóa bảng cũ: transactions trước vì nó tham chiếu users
IF OBJECT_ID('dbo.transactions', 'U') IS NOT NULL DROP TABLE dbo.transactions;
IF OBJECT_ID('dbo.users', 'U') IS NOT NULL DROP TABLE dbo.users;
GO

CREATE TABLE users (
    user_id     INT PRIMARY KEY,
    signup_date DATE,
    city        VARCHAR(10),
    ab_group    VARCHAR(10)
);

CREATE TABLE transactions (
    txn_id      INT PRIMARY KEY,
    user_id     INT REFERENCES users(user_id),
    txn_time    DATETIME,
    service     VARCHAR(20),
    amount_vnd  BIGINT,
    status      VARCHAR(20)
);
GO