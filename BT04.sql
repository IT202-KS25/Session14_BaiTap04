-- Input: p_patient_id INT, p_amount DECIMAL(18,2)
-- Output: p_messageVARCHAR(255)

-- Chiến lược 1: Chạy thẳng lệnh cập nhật + bắt Exception
-- Cách hoạt động: 
-- Thực hiện UPDATE trừ tiền ví
-- Thực hiện UPDATE giảm công nợ
-- Nếu có lỗi SQL thì dùng ROLLBACK

-- Chiến lược 2: Kiểm tra dữ liệu trước rồi mới cập nhật
-- Cách hoạt động: 
-- Đọc số dư ví trước --> Kiểm tra: số tiền có hợp lệ không , ví có đủ tiền không
-- Nếu vi phạm:
-- chủ động rollback
-- trả thông báo lỗi
-- Chỉ cập nhật khi dữ liệu hợp lệ hoàn toàn

-- Lựa chọn giải pháp --> chọn Chiến lược 2 vì:
-- Chủ động kiểm tra dữ liệu trước khi cập nhật
-- Ngăn ví âm
-- Ngăn thanh toán số tiền âm
-- Đảm bảo dữ liệu luôn đúng nghiệp vụ
-- An toàn hơn trong hệ thống tài chính

DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2),
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_balance DECIMAL(18,2);

    START TRANSACTION;
    SELECT balance INTO v_balance
    FROM Wallets
    WHERE patient_id = p_patient_id;

    -- Kiểm tra số tiền hợp lệ
    IF p_amount <= 0 THEN
        ROLLBACK;
        SET p_message = 'Loi: So tien thanh toan phai lon hon 0';
        
    -- Kiểm tra đủ tiền
    ELSEIF v_balance < p_amount THEN
        ROLLBACK;
        SET p_message = 'Loi: So du vi khong du';

    ELSE
        -- Trừ tiền ví
        UPDATE Wallets
        SET balance = balance - p_amount
        WHERE patient_id = p_patient_id;

        -- Giảm công nợ
        UPDATE Patient_Invoices
        SET total_due = total_due - p_amount
        WHERE patient_id = p_patient_id;

        COMMIT;
        SET p_message = 'Thanh toan thanh cong';
    END IF;
END //

DELIMITER ;

-- THỬ: 
-- TH1. Giao dịch hợp lệ: Bệnh nhân 1 có 500000.
CALL PayHospitalFee(1, 200000, @msg);
SELECT @msg;
-- Kết quả: Thanh toan thanh cong

-- TH2:Không đủ tiền: Ví dụ thanh toán 900000.
CALL PayHospitalFee(1, 900000, @msg);
SELECT @msg;
-- Kết quả: Loi: So du vi khong du

-- TH3: Truyền số tiền âm
CALL PayHospitalFee(1, -50000, @msg);
SELECT @msg;
-- Kết quả: Loi: So tien thanh toan phai lon hon 0