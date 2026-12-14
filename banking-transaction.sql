-- A. Tạo database
CREATE DATABASE IF NOT EXISTS banking_transaction
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE banking_transaction;

-- B. Bảng danh mục hạn mức
CREATE TABLE danh_muc_hmgd (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    gia_tri DECIMAL(20,2) NOT NULL,
    thoi_han DATE NOT NULL,

    CONSTRAINT chk_hmgd_gia_tri
        CHECK (gia_tri > 0)
) ENGINE = InnoDB;

-- C. Bảng khách hàng
CREATE TABLE khach_hang (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ma_khach_hang VARCHAR(50) NOT NULL,
    cif VARCHAR(50) NOT NULL,
    tgd DECIMAL(20,2) NOT NULL DEFAULT 0,
    danh_muc_hmgd_id BIGINT NOT NULL,

    CONSTRAINT uk_khach_hang_cif
        UNIQUE (cif),

    CONSTRAINT chk_khach_hang_tgd
        CHECK (tgd >= 0),

    CONSTRAINT fk_khach_hang_hmgd
        FOREIGN KEY (danh_muc_hmgd_id)
        REFERENCES danh_muc_hmgd(id)
) ENGINE = InnoDB;

-- D. Bảng lệnh
CREATE TABLE lenh (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ma_lenh VARCHAR(50) NOT NULL,
    cif VARCHAR(50) NOT NULL,
    gia_tri_giao_dich DECIMAL(20,2) NOT NULL,
    ngay_dat_lenh DATE NOT NULL,

    trang_thai VARCHAR(20) NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uk_lenh_ma_lenh
        UNIQUE (ma_lenh),

    CONSTRAINT fk_lenh_khach_hang
        FOREIGN KEY (cif)
        REFERENCES khach_hang(cif),

    CONSTRAINT chk_lenh_gia_tri
        CHECK (gia_tri_giao_dich > 0),

    CONSTRAINT chk_lenh_trang_thai
        CHECK (trang_thai IN (
            'ACCEPTED',
            'REJECTED',
            'CANCELLED'
        ))
) ENGINE = InnoDB;


-- Dữ liệu mẫu
INSERT INTO danh_muc_hmgd (gia_tri, thoi_han)
VALUES
(100000000, '2026-12-31'),
(50000000, '2026-12-20');

INSERT INTO khach_hang (
    ma_khach_hang,
    cif,
    tgd,
    danh_muc_hmgd_id
)
VALUES
('KH001', 'CIF001', 20000000, 1),
('KH002', 'CIF002', 45000000, 2),
('KH003', 'CIF003', 10000000, 1);

-- Stored Procedure kiểm tra thời hạn
DELIMITER //

CREATE PROCEDURE sp_check_thoi_han_giao_dich(
    IN p_cif VARCHAR(50),
    IN p_ngay_dat_lenh DATE,

    OUT o_ket_qua VARCHAR(10),
    OUT o_thong_bao VARCHAR(255)
)
BEGIN
    DECLARE v_thoi_han DATE;
    DECLARE v_count INT DEFAULT 0;

    SET o_ket_qua = 'FAIL';

    IF p_cif IS NULL OR p_cif = '' THEN
        SET o_thong_bao = 'CIF khong hop le';

    ELSEIF p_ngay_dat_lenh IS NULL THEN
        SET o_thong_bao = 'Ngay dat lenh khong hop le';

    ELSE
        SELECT COUNT(*)
        INTO v_count
        FROM khach_hang kh
        JOIN danh_muc_hmgd dm
            ON kh.danh_muc_hmgd_id = dm.id
        WHERE kh.cif = p_cif;

        IF v_count = 0 THEN
            SET o_thong_bao = 'Khach hang khong ton tai';

        ELSE
            SELECT dm.thoi_han
            INTO v_thoi_han
            FROM khach_hang kh
            JOIN danh_muc_hmgd dm
                ON kh.danh_muc_hmgd_id = dm.id
            WHERE kh.cif = p_cif;

            IF p_ngay_dat_lenh <= v_thoi_han THEN
                SET o_ket_qua = 'PASS';
                SET o_thong_bao = 'Thoi han hop le';
            ELSE
                SET o_thong_bao = 'Giao dich vuot thoi han HMGD';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;

-- Stored Procedure kiểm tra hạn mức
DELIMITER //

CREATE PROCEDURE sp_check_han_muc_giao_dich(
    IN p_cif VARCHAR(50),
    IN p_gia_tri_giao_dich DECIMAL(20,2),

    OUT o_ket_qua VARCHAR(10),
    OUT o_thong_bao VARCHAR(255)
)
BEGIN
    DECLARE v_tgd DECIMAL(20,2);
    DECLARE v_han_muc DECIMAL(20,2);
    DECLARE v_count INT DEFAULT 0;

    SET o_ket_qua = 'FAIL';

    IF p_cif IS NULL OR p_cif = '' THEN
        SET o_thong_bao = 'CIF khong hop le';

    ELSEIF p_gia_tri_giao_dich IS NULL
        OR p_gia_tri_giao_dich <= 0 THEN

        SET o_thong_bao = 'Gia tri giao dich khong hop le';

    ELSE
        SELECT COUNT(*)
        INTO v_count
        FROM khach_hang
        WHERE cif = p_cif;

        IF v_count = 0 THEN
            SET o_thong_bao = 'Khach hang khong ton tai';

        ELSE
            SELECT
                kh.tgd,
                dm.gia_tri
            INTO
                v_tgd,
                v_han_muc
            FROM khach_hang kh
            JOIN danh_muc_hmgd dm
                ON kh.danh_muc_hmgd_id = dm.id
            WHERE kh.cif = p_cif;

            IF v_tgd + p_gia_tri_giao_dich <= v_han_muc THEN
                SET o_ket_qua = 'PASS';
                SET o_thong_bao = 'Han muc hop le';
            ELSE
                SET o_thong_bao = 'Vuot han muc giao dich';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;









