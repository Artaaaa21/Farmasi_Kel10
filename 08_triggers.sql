-- 08_triggers.sql
-- =====================================================================
-- Tahap 7 & 8 : Trigger Stok Otomatis & Audit Log
-- Database    : db_farmasi_pplg2_kel10
-- Kelompok    : 10 (Riyandi, Owen, Ghani)
-- Prasyarat   : 01_ddl_init.sql dan 02_dml_data.sql sudah dijalankan.
--               Jalankan juga bagian G (PEMBERSIHAN DATA UJI) pada
--               07_stored_procedure.sql agar stok ob1 kembali 100
--               dan transaksi tran6 dihapus.
-- Isi         : A. Trigger stok otomatis
--               B. Trigger audit log tb_obat
--               C. Uji trigger & screenshot
--               D. Pembersihan data uji
--
-- CATATAN:
-- 1. Tabel audit memakai tb_log_farmasi yang sudah tersedia di Tahap 1.
-- 2. Trigger stok hanya berlaku untuk transaksi yang dibuat SETELAH
--    trigger ini dibuat. Data tran1-tran5 tidak akan diproses ulang.
-- 3. Di phpMyAdmin, jika DELIMITER bermasalah, hapus baris DELIMITER
--    lalu ubah kotak "Delimiter" menjadi //.
-- =====================================================================

USE db_farmasi_pplg2_kel10;

-- =====================================================================
-- A. TRIGGER STOK OTOMATIS
-- =====================================================================
-- Setiap transaksi obat baru akan otomatis mengurangi stok obat
-- sesuai nilai jumlah_beli.

DROP TRIGGER IF EXISTS trg_kurangi_stok_otomatis;
DELIMITER //
CREATE TRIGGER trg_kurangi_stok_otomatis
AFTER INSERT ON tb_transaksi_obat
FOR EACH ROW
BEGIN
    UPDATE tb_obat
    SET stok = stok - NEW.jumlah_beli
    WHERE id_obat = NEW.id_obat;
END //
DELIMITER ;

-- =====================================================================
-- B. TRIGGER AUDIT LOG TB_OBAT
-- =====================================================================
-- Audit log disimpan pada tb_log_farmasi.
-- Format rincian dibuat singkat agar muat pada VARCHAR(255).

-- B1. Audit saat obat baru ditambahkan
DROP TRIGGER IF EXISTS trg_audit_obat_insert;
DELIMITER //
CREATE TRIGGER trg_audit_obat_insert
AFTER INSERT ON tb_obat
FOR EACH ROW
BEGIN
    INSERT INTO tb_log_farmasi (nama_operasi, rincian, waktu_eksekusi)
    VALUES (
        'INSERT OBAT',
        CONCAT(
            'Obat ', NEW.id_obat, ' (', NEW.nama_obat, ') ditambahkan. ',
            'Harga=', IFNULL(NEW.harga_satuan, 0),
            ', Stok=', IFNULL(NEW.stok, 0)
        ),
        NOW()
    );
END //
DELIMITER ;

-- B2. Audit saat data obat diubah
DROP TRIGGER IF EXISTS trg_audit_obat_update;
DELIMITER //
CREATE TRIGGER trg_audit_obat_update
AFTER UPDATE ON tb_obat
FOR EACH ROW
BEGIN
    INSERT INTO tb_log_farmasi (nama_operasi, rincian, waktu_eksekusi)
    VALUES (
        'UPDATE OBAT',
        CONCAT(
            'Obat ', OLD.id_obat, ' (', OLD.nama_obat, ') diubah. ',
            'Stok lama=', IFNULL(OLD.stok, 0),
            ', stok baru=', IFNULL(NEW.stok, 0),
            ', harga lama=', IFNULL(OLD.harga_satuan, 0),
            ', harga baru=', IFNULL(NEW.harga_satuan, 0)
        ),
        NOW()
    );
END //
DELIMITER ;

-- B3. Audit saat data obat dihapus
DROP TRIGGER IF EXISTS trg_audit_obat_delete;
DELIMITER //
CREATE TRIGGER trg_audit_obat_delete
AFTER DELETE ON tb_obat
FOR EACH ROW
BEGIN
    INSERT INTO tb_log_farmasi (nama_operasi, rincian, waktu_eksekusi)
    VALUES (
        'DELETE OBAT',
        CONCAT(
            'Obat ', OLD.id_obat, ' (', OLD.nama_obat, ') dihapus. ',
            'Stok terakhir=', IFNULL(OLD.stok, 0)
        ),
        NOW()
    );
END //
DELIMITER ;

-- =====================================================================
-- C. UJI TRIGGER (SCREENSHOT)
-- =====================================================================

-- C1. Cek stok awal ob1
-- Jika bagian G pada 07 sudah dijalankan, stok ob1 = 100.
SELECT id_obat, nama_obat, stok
FROM tb_obat
WHERE id_obat = 'ob1';

-- C2. Uji trigger pengurangan stok otomatis
-- Transaksi tran10: pas1 membeli ob1 sebanyak 5.
-- Hasil yang diharapkan: stok ob1 berubah dari 100 menjadi 95.
INSERT INTO tb_transaksi_obat
    (id_transaksi, id_pasien, id_obat, tanggal_transaksi, jumlah_beli, total_bayar, status_transaksi)
VALUES
    ('tran10', 'pas1', 'ob1', CURDATE(), 5, 25000, 'SELESAI');

-- Bukti stok otomatis berkurang: 100 -> 95
SELECT id_obat, nama_obat, stok
FROM tb_obat
WHERE id_obat = 'ob1';

-- Bukti transaksi tersimpan
SELECT id_transaksi, id_pasien, id_obat, jumlah_beli, total_bayar, status_transaksi
FROM tb_transaksi_obat
WHERE id_transaksi = 'tran10';

-- C3. Uji trigger audit INSERT
-- Menambah obat uji, lalu tb_log_farmasi otomatis terisi.
INSERT INTO tb_obat
    (id_obat, id_golongan, id_pemasok, nama_obat, harga_satuan, stok)
VALUES
    ('ob11', 'gol1', 'PBF1', 'Obat Uji Trigger', 5000, 20);

-- Bukti audit log INSERT
SELECT id_log, nama_operasi, rincian, waktu_eksekusi
FROM tb_log_farmasi
WHERE rincian LIKE '%ob11%'
ORDER BY id_log DESC;

-- C4. Uji trigger audit UPDATE
-- Mengubah harga obat uji dari 5000 menjadi 6000.
UPDATE tb_obat
SET harga_satuan = 6000
WHERE id_obat = 'ob11';

-- Bukti audit log UPDATE
SELECT id_log, nama_operasi, rincian, waktu_eksekusi
FROM tb_log_farmasi
WHERE rincian LIKE '%ob11%'
ORDER BY id_log DESC;

-- C5. Uji trigger audit DELETE
DELETE FROM tb_obat
WHERE id_obat = 'ob11';

-- Bukti audit log DELETE
SELECT id_log, nama_operasi, rincian, waktu_eksekusi
FROM tb_log_farmasi
WHERE rincian LIKE '%ob11%'
ORDER BY id_log DESC;

-- C6. Menampilkan seluruh audit log terbaru
SELECT id_log, nama_operasi, rincian, waktu_eksekusi
FROM tb_log_farmasi
ORDER BY waktu_eksekusi DESC, id_log DESC;

-- C7. Menampilkan daftar trigger
SHOW TRIGGERS FROM db_farmasi_pplg2_kel10;

-- =====================================================================
-- D. PEMBERSIHAN DATA UJI
-- =====================================================================
-- Jalankan setelah seluruh screenshot selesai.
-- Data kembali mendekati kondisi awal: 10 obat dan 5 transaksi.

DELETE FROM tb_transaksi_obat
WHERE id_transaksi = 'tran10';

UPDATE tb_obat
SET stok = 100
WHERE id_obat = 'ob1';

-- Opsional: hapus log audit uji ob11.
-- Hapus tanda -- jika ingin membersihkan log uji.
-- DELETE FROM tb_log_farmasi WHERE rincian LIKE '%ob11%';

-- Bukti data kembali normal: 10 obat dan 5 transaksi
SELECT 'tb_obat' AS tabel, COUNT(*) AS jumlah
FROM tb_obat
UNION ALL
SELECT 'tb_transaksi_obat', COUNT(*)
FROM tb_transaksi_obat
UNION ALL
SELECT 'tb_log_farmasi', COUNT(*)
FROM tb_log_farmasi;
