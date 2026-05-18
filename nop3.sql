-- =======================================================
-- 1. TẠO BẢNG LƯU NHẬT KÝ BIẾN ĐỘNG GIÁ
-- =======================================================
CREATE TABLE IF NOT EXISTS Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(15, 2) NOT NULL,
    new_price DECIMAL(15, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    price_difference DECIMAL(15, 2) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =======================================================
-- 2. TẠO TRIGGER KIỂM SOÁT VÀ GHI LOG
-- =======================================================
DROP TRIGGER IF EXISTS TRG_Control_Medicine_Price;

DELIMITER //

CREATE TRIGGER TRG_Control_Medicine_Price
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Trường hợp 1: Chặn nếu giá mới nhỏ hơn hoặc bằng 0
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
        
    -- Trường hợp 2: Chỉ xử lý ghi log khi CÓ sự thay đổi về giá
    ELSEIF NEW.price <> OLD.price THEN
    
        -- Sub-case A: TĂNG GIÁ
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, price_difference)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', (NEW.price - OLD.price));
            
        -- Sub-case B: GIẢM GIÁ
        ELSEIF NEW.price < OLD.price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, price_difference)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', (OLD.price - NEW.price));
        END IF;
        
    END IF;
    -- Nếu sửa thông tin khác mà giá giữ nguyên, trigger không chạy vào nhánh nào -> Không sinh log rác.
END //

DELIMITER ;
UPDATE Medicines 
SET price = 150000 
WHERE medicine_id = 1;

-- Kiểm tra bảng log xem đã ghi nhận 'TĂNG GIÁ' chưa:
SELECT * FROM Price_Changes_Log;

UPDATE Medicines 
SET price = 80000 
WHERE medicine_id = 2;

-- Kiểm tra bảng log xem đã ghi nhận 'GIẢM GIÁ' chưa:
SELECT * FROM Price_Changes_Log;

UPDATE Medicines 
SET stock_quantity = 500 
WHERE medicine_id = 3;

-- Kiểm tra bảng log (Kết quả mong muốn: KHÔNG có dòng log mới nào sinh ra)
SELECT * FROM Price_Changes_Log;

UPDATE Medicines 
SET price = -5000 
WHERE medicine_id = 4;

-- Kết quả mong muốn: Hệ thống từ chối thực thi và hiển thị thông báo:
-- "Error Code: 1644. Lỗi: Giá thuốc mới không hợp lệ"