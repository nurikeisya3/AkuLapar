-- =====================================================================
-- DATABASE : AkuLapar - Food Waste Management (Blindbox Marketplace)
-- Kelompok : AkuLapar
-- Anggota  : Salsabila Nur Aulia (2902722033)
--            Ni Putu Nuri Keisyarani (2902729052)
--            Nasyatra Athalliya Zakdyfa (2902569076)
-- DBMS     : MySQL 8.x / MariaDB 10.5+
-- Isi      : 14 tabel, data dummy, 5 view, 5 stored procedure
-- =====================================================================

DROP DATABASE IF EXISTS akulapar;
CREATE DATABASE akulapar CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE akulapar;

-- =====================================================================
-- 1. DDL (CREATE TABLE)
-- =====================================================================

CREATE TABLE roles (
    role_id     INT AUTO_INCREMENT PRIMARY KEY,
    role_name   VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE cities (
    city_id     INT AUTO_INCREMENT PRIMARY KEY,
    city_name   VARCHAR(50) NOT NULL UNIQUE,
    province    VARCHAR(50) NOT NULL
);

CREATE TABLE users (
    user_id       INT AUTO_INCREMENT PRIMARY KEY,
    role_id       INT NOT NULL,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(100) NOT NULL UNIQUE,
    phone         VARCHAR(20)  NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
);

CREATE TABLE merchant_categories (
    merchant_category_id   INT AUTO_INCREMENT PRIMARY KEY,
    merchant_category_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE merchants (
    merchant_id          INT AUTO_INCREMENT PRIMARY KEY,
    owner_id             INT NOT NULL,
    merchant_category_id INT NOT NULL,
    city_id              INT NOT NULL,
    merchant_name        VARCHAR(100) NOT NULL,
    address              VARCHAR(200) NOT NULL,
    phone                VARCHAR(20)  NOT NULL,
    is_verified          BOOLEAN NOT NULL DEFAULT FALSE,
    created_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_merchants_owner    FOREIGN KEY (owner_id) REFERENCES users(user_id),
    CONSTRAINT fk_merchants_category FOREIGN KEY (merchant_category_id) REFERENCES merchant_categories(merchant_category_id),
    CONSTRAINT fk_merchants_city     FOREIGN KEY (city_id) REFERENCES cities(city_id)
);

CREATE TABLE food_categories (
    food_category_id   INT AUTO_INCREMENT PRIMARY KEY,
    food_category_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE blindbox_offers (
    offer_id            INT AUTO_INCREMENT PRIMARY KEY,
    merchant_id         INT NOT NULL,
    title               VARCHAR(100) NOT NULL,
    description         VARCHAR(255),
    original_value      DECIMAL(10,2) NOT NULL,   -- perkiraan nilai normal isi box
    price               DECIMAL(10,2) NOT NULL,   -- harga jual blindbox
    est_weight_kg       DECIMAL(5,2)  NOT NULL,   -- perkiraan berat makanan per box
    qty_total           INT NOT NULL,
    qty_available       INT NOT NULL,
    offer_date          DATE NOT NULL,
    pickup_start        TIME NOT NULL,
    pickup_end          TIME NOT NULL,
    offer_status        ENUM('active','sold_out','expired','cancelled') NOT NULL DEFAULT 'active',
    CONSTRAINT fk_offers_merchant FOREIGN KEY (merchant_id) REFERENCES merchants(merchant_id),
    CONSTRAINT chk_offer_price  CHECK (price > 0 AND price < original_value),
    CONSTRAINT chk_offer_qty    CHECK (qty_total > 0 AND qty_available >= 0 AND qty_available <= qty_total),
    CONSTRAINT chk_offer_time   CHECK (pickup_end > pickup_start)
);

-- Relasi many-to-many: satu blindbox bisa berisi beberapa kategori makanan
CREATE TABLE offer_categories (
    offer_id         INT NOT NULL,
    food_category_id INT NOT NULL,
    PRIMARY KEY (offer_id, food_category_id),
    CONSTRAINT fk_oc_offer FOREIGN KEY (offer_id) REFERENCES blindbox_offers(offer_id),
    CONSTRAINT fk_oc_food  FOREIGN KEY (food_category_id) REFERENCES food_categories(food_category_id)
);

CREATE TABLE payment_methods (
    payment_method_id   INT AUTO_INCREMENT PRIMARY KEY,
    payment_method_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE orders (
    order_id     INT AUTO_INCREMENT PRIMARY KEY,
    customer_id  INT NOT NULL,
    order_date   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status ENUM('pending','paid','picked_up','cancelled','expired') NOT NULL DEFAULT 'pending',
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES users(user_id)
);

CREATE TABLE order_items (
    order_id   INT NOT NULL,
    offer_id   INT NOT NULL,
    quantity   INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,   -- harga saat transaksi (histori)
    PRIMARY KEY (order_id, offer_id),
    CONSTRAINT fk_oi_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_oi_offer FOREIGN KEY (offer_id) REFERENCES blindbox_offers(offer_id),
    CONSTRAINT chk_oi_qty CHECK (quantity > 0)
);

CREATE TABLE payments (
    payment_id        INT AUTO_INCREMENT PRIMARY KEY,
    order_id          INT NOT NULL UNIQUE,
    payment_method_id INT NOT NULL,
    amount            DECIMAL(10,2) NOT NULL,
    payment_status    ENUM('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
    paid_at           DATETIME NULL,
    CONSTRAINT fk_pay_order  FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_pay_method FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
);

CREATE TABLE pickups (
    pickup_id      INT AUTO_INCREMENT PRIMARY KEY,
    order_id       INT NOT NULL UNIQUE,
    pickup_code    VARCHAR(20) NOT NULL UNIQUE,
    pickup_status  ENUM('waiting','completed','missed') NOT NULL DEFAULT 'waiting',
    picked_up_at   DATETIME NULL,
    CONSTRAINT fk_pickup_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE reviews (
    review_id   INT AUTO_INCREMENT PRIMARY KEY,
    order_id    INT NOT NULL UNIQUE,
    rating      TINYINT NOT NULL,
    comment     VARCHAR(255),
    created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5)
);

-- =====================================================================
-- 2. DATA DUMMY
-- =====================================================================

INSERT INTO roles (role_id, role_name) VALUES
(1,'admin'), (2,'merchant'), (3,'customer');

INSERT INTO cities (city_id, city_name, province) VALUES
(1,'Kota Malang','Jawa Timur'),
(2,'Kota Batu','Jawa Timur'),
(3,'Kabupaten Malang','Jawa Timur');

-- Password dummy: Password123 (di-hash SHA-256)
INSERT INTO users (user_id, role_id, full_name, email, phone, password_hash, created_at) VALUES
(1, 1,'Admin AkuLapar',     'admin@akulapar.id',       '081200000001', SHA2('Password123',256), '2026-09-01 08:00:00'),
-- Pemilik merchant
(2, 2,'Budi Santoso',       'budi@rotibahagia.id',     '081234500002', SHA2('Password123',256), '2026-09-05 09:00:00'),
(3, 2,'Rini Wahyuni',       'rini@nasiburini.id',      '081234500003', SHA2('Password123',256), '2026-09-06 10:00:00'),
(4, 2,'Sinta Dewi',         'sinta@kopisenja.id',      '081234500004', SHA2('Password123',256), '2026-09-07 11:00:00'),
(5, 2,'Hendra Gunawan',     'hendra@sakurabento.id',   '081234500005', SHA2('Password123',256), '2026-09-08 09:30:00'),
(6, 2,'Agus Setiawan',      'agus@segarjaya.id',       '081234500006', SHA2('Password123',256), '2026-09-10 13:00:00'),
(7, 2,'Wayan Suartana',     'wayan@dapurbatu.id',      '081234500007', SHA2('Password123',256), '2026-09-12 14:00:00'),
-- Customer
(8, 3,'Rizky Pratama',      'rizky.p@gmail.com',       '082111000008', SHA2('Password123',256), '2026-10-01 08:15:00'),
(9, 3,'Anisa Putri',        'anisa.putri@gmail.com',   '082111000009', SHA2('Password123',256), '2026-10-02 09:20:00'),
(10,3,'Dimas Saputra',      'dimas.s@gmail.com',       '082111000010', SHA2('Password123',256), '2026-10-03 10:05:00'),
(11,3,'Citra Lestari',      'citra.l@gmail.com',       '082111000011', SHA2('Password123',256), '2026-10-05 16:40:00'),
(12,3,'Bagas Wicaksono',    'bagas.w@gmail.com',       '082111000012', SHA2('Password123',256), '2026-10-07 12:00:00'),
(13,3,'Fitri Handayani',    'fitri.h@gmail.com',       '082111000013', SHA2('Password123',256), '2026-10-10 18:30:00'),
(14,3,'Yoga Permana',       'yoga.p@gmail.com',        '082111000014', SHA2('Password123',256), '2026-10-12 07:45:00'),
(15,3,'Nadia Kusuma',       'nadia.k@gmail.com',       '082111000015', SHA2('Password123',256), '2026-10-15 20:10:00'),
(16,3,'Fajar Nugroho',      'fajar.n@gmail.com',       '082111000016', SHA2('Password123',256), '2026-10-20 11:25:00'),
(17,3,'Maya Anggraini',     'maya.a@gmail.com',        '082111000017', SHA2('Password123',256), '2026-10-25 15:50:00');

INSERT INTO merchant_categories (merchant_category_id, merchant_category_name) VALUES
(1,'Bakery'),
(2,'Warung / Rumah Makan'),
(3,'Cafe'),
(4,'Restoran'),
(5,'Minimarket');

INSERT INTO merchants (merchant_id, owner_id, merchant_category_id, city_id, merchant_name, address, phone, is_verified, created_at) VALUES
(1, 2, 1, 1,'Roti Bahagia Bakery',  'Jl. Soekarno Hatta No. 12, Lowokwaru',  '0341-555001', TRUE,  '2026-09-05 10:00:00'),
(2, 3, 2, 1,'Warung Nasi Bu Rini',  'Jl. Kawi No. 45, Klojen',               '0341-555002', TRUE,  '2026-09-06 11:00:00'),
(3, 4, 3, 1,'Kopi & Kue Senja',     'Jl. Ijen Boulevard No. 8, Klojen',      '0341-555003', TRUE,  '2026-09-07 12:00:00'),
(4, 5, 4, 1,'Sakura Bento',         'Jl. Veteran No. 100, Lowokwaru',        '0341-555004', TRUE,  '2026-09-08 10:30:00'),
(5, 6, 5, 2,'Minimarket Segar Jaya','Jl. Diponegoro No. 21, Batu',           '0341-555005', TRUE,  '2026-09-10 14:00:00'),
(6, 7, 4, 2,'Dapur Batu Resto',     'Jl. Panglima Sudirman No. 3, Batu',     '0341-555006', FALSE, '2026-09-12 15:00:00');

INSERT INTO food_categories (food_category_id, food_category_name) VALUES
(1,'Roti & Kue'),
(2,'Nasi & Lauk'),
(3,'Minuman'),
(4,'Camilan'),
(5,'Makanan Jepang'),
(6,'Western');

INSERT INTO blindbox_offers
(offer_id, merchant_id, title, description, original_value, price, est_weight_kg, qty_total, qty_available, offer_date, pickup_start, pickup_end, offer_status) VALUES
-- Hari ini (2026-11-25)
(1, 1,'Blindbox Roti Sore',     'Aneka roti & pastry sisa produksi hari ini', 60000, 15000, 0.80, 6, 2, '2026-11-25','18:00:00','20:00:00','active'),
(2, 1,'Blindbox Pastry Lembut', 'Croissant, danish, dan donat',               75000, 20000, 0.70, 4, 0, '2026-11-25','16:00:00','17:30:00','sold_out'),
(3, 2,'Blindbox Nasi Hemat',    'Nasi + 2 lauk + sayur, isi acak',            45000, 12000, 0.60, 6, 3, '2026-11-25','20:00:00','21:30:00','active'),
(4, 3,'Blindbox Kue & Kopi',    'Potongan kue dan 1 minuman',                 70000, 22000, 0.50, 6, 6, '2026-11-25','19:00:00','21:00:00','active'),
(5, 4,'Blindbox Bento Malam',   'Bento / sushi roll isi acak',                90000, 25000, 0.70, 5, 2, '2026-11-25','20:30:00','21:30:00','active'),
-- Besok (2026-11-26)
(6, 5,'Blindbox Snack Mix',     'Camilan & roti kemasan mendekati tanggal terbaik', 50000, 12000, 0.90, 10, 10, '2026-11-26','19:00:00','21:00:00','active'),
(7, 6,'Blindbox Western',       'Pasta / steak / salad, isi acak',            85000, 24000, 0.80, 5, 5, '2026-11-26','20:00:00','21:30:00','active'),
-- Kemarin (2026-11-24)
(8, 2,'Blindbox Nasi Hemat',    'Nasi + 2 lauk + sayur, isi acak',            45000, 12000, 0.60, 5, 0, '2026-11-24','20:00:00','21:30:00','sold_out'),
(9, 1,'Blindbox Roti Sore',     'Aneka roti & pastry sisa produksi hari ini', 60000, 15000, 0.80, 6, 1, '2026-11-24','18:00:00','20:00:00','expired'),
(10,3,'Blindbox Kue & Kopi',    'Potongan kue dan 1 minuman',                 70000, 22000, 0.50, 4, 2, '2026-11-24','19:00:00','21:00:00','expired');

INSERT INTO offer_categories (offer_id, food_category_id) VALUES
(1,1),(2,1),(3,2),(4,1),(4,3),(5,5),(6,4),(6,1),(7,6),(8,2),(9,1),(10,1),(10,3);

INSERT INTO payment_methods (payment_method_id, payment_method_name) VALUES
(1,'QRIS'),(2,'GoPay'),(3,'OVO'),(4,'Transfer Bank'),(5,'ShopeePay');

INSERT INTO orders (order_id, customer_id, order_date, order_status) VALUES
(1,  8,'2026-11-25 10:15:00','picked_up'),
(2,  9,'2026-11-25 11:02:00','picked_up'),
(3, 10,'2026-11-25 12:30:00','paid'),
(4, 11,'2026-11-25 09:40:00','picked_up'),
(5, 12,'2026-11-25 09:55:00','picked_up'),
(6, 13,'2026-11-25 13:10:00','paid'),
(7,  8,'2026-11-25 14:20:00','paid'),
(8, 14,'2026-11-25 15:05:00','paid'),
(9, 15,'2026-11-25 15:45:00','paid'),
(10, 9,'2026-11-24 12:00:00','picked_up'),
(11,16,'2026-11-24 13:15:00','picked_up'),
(12,10,'2026-11-24 14:00:00','expired'),
(13,17,'2026-11-24 14:30:00','picked_up'),
(14,12,'2026-11-24 16:10:00','picked_up'),
(15,13,'2026-11-24 16:45:00','picked_up'),
(16,11,'2026-11-25 16:20:00','cancelled');

INSERT INTO order_items (order_id, offer_id, quantity, unit_price) VALUES
(1, 1,2,15000),(2, 1,1,15000),(3, 1,1,15000),
(4, 2,2,20000),(5, 2,2,20000),
(6, 3,1,12000),(7, 3,2,12000),
(8, 5,1,25000),(9, 5,2,25000),
(10,8,3,12000),(11,8,2,12000),
(12,9,2,15000),(13,9,3,15000),
(14,10,1,22000),(15,10,1,22000),
(16,4,1,22000);

INSERT INTO payments (payment_id, order_id, payment_method_id, amount, payment_status, paid_at) VALUES
(1, 1, 1, 30000,'paid',    '2026-11-25 10:16:00'),
(2, 2, 2, 15000,'paid',    '2026-11-25 11:03:00'),
(3, 3, 1, 15000,'paid',    '2026-11-25 12:31:00'),
(4, 4, 3, 40000,'paid',    '2026-11-25 09:41:00'),
(5, 5, 2, 40000,'paid',    '2026-11-25 09:56:00'),
(6, 6, 5, 12000,'paid',    '2026-11-25 13:11:00'),
(7, 7, 1, 24000,'paid',    '2026-11-25 14:21:00'),
(8, 8, 2, 25000,'paid',    '2026-11-25 15:06:00'),
(9, 9, 4, 50000,'paid',    '2026-11-25 15:50:00'),
(10,10, 1, 36000,'paid',   '2026-11-24 12:01:00'),
(11,11, 3, 24000,'paid',   '2026-11-24 13:16:00'),
(12,12, 2, 30000,'paid',   '2026-11-24 14:01:00'),
(13,13, 1, 45000,'paid',   '2026-11-24 14:31:00'),
(14,14, 5, 22000,'paid',   '2026-11-24 16:11:00'),
(15,15, 1, 22000,'paid',   '2026-11-24 16:46:00'),
(16,16, 2, 22000,'refunded','2026-11-25 16:21:00');

INSERT INTO pickups (pickup_id, order_id, pickup_code, pickup_status, picked_up_at) VALUES
(1, 1,'AKL-00001','completed','2026-11-25 18:20:00'),
(2, 2,'AKL-00002','completed','2026-11-25 18:35:00'),
(3, 3,'AKL-00003','waiting',  NULL),
(4, 4,'AKL-00004','completed','2026-11-25 16:10:00'),
(5, 5,'AKL-00005','completed','2026-11-25 16:25:00'),
(6, 6,'AKL-00006','waiting',  NULL),
(7, 7,'AKL-00007','waiting',  NULL),
(8, 8,'AKL-00008','waiting',  NULL),
(9, 9,'AKL-00009','waiting',  NULL),
(10,10,'AKL-00010','completed','2026-11-24 20:15:00'),
(11,11,'AKL-00011','completed','2026-11-24 20:40:00'),
(12,12,'AKL-00012','missed',   NULL),
(13,13,'AKL-00013','completed','2026-11-24 18:45:00'),
(14,14,'AKL-00014','completed','2026-11-24 19:30:00'),
(15,15,'AKL-00015','completed','2026-11-24 19:50:00');

INSERT INTO reviews (review_id, order_id, rating, comment, created_at) VALUES
(1, 1,5,'Isinya banyak banget, rotinya masih fresh!',          '2026-11-25 19:00:00'),
(2, 2,4,'Worth it, cuma pengen tau isinya apa lagi besok',      '2026-11-25 19:10:00'),
(3, 4,5,'Croissant enak, harga super murah',                    '2026-11-25 17:00:00'),
(4, 5,4,'Mantap, pickup cepat',                                 '2026-11-25 17:15:00'),
(5,10,5,'Porsi besar, lauknya lengkap',                         '2026-11-24 21:00:00'),
(6,11,3,'Enak tapi lauknya kurang sesuai selera',               '2026-11-24 21:10:00'),
(7,13,5,'Roti masih lembut, bakal beli lagi',                   '2026-11-24 19:30:00'),
(8,14,4,'Kuenya enak, kopinya lumayan',                         '2026-11-24 20:00:00'),
(9,15,5,'Seru karena kayak kejutan, enak juga',                 '2026-11-24 20:20:00');

-- =====================================================================
-- 3. VIEW
-- =====================================================================

-- V1: blindbox yang masih tersedia untuk dibeli (alur "cek resto & stok")
CREATE VIEW v_available_offers AS
SELECT  o.offer_id,
        m.merchant_name,
        c.city_name,
        m.address,
        o.title,
        o.original_value,
        o.price,
        ROUND((1 - o.price / o.original_value) * 100, 0) AS discount_percent,
        o.qty_available,
        o.offer_date,
        o.pickup_start,
        o.pickup_end,
        GROUP_CONCAT(fc.food_category_name ORDER BY fc.food_category_name SEPARATOR ', ') AS food_categories
FROM    blindbox_offers o
JOIN    merchants m   ON m.merchant_id = o.merchant_id
JOIN    cities c      ON c.city_id = m.city_id
LEFT JOIN offer_categories oc ON oc.offer_id = o.offer_id
LEFT JOIN food_categories fc  ON fc.food_category_id = oc.food_category_id
WHERE   o.offer_status = 'active' AND o.qty_available > 0
GROUP BY o.offer_id, m.merchant_name, c.city_name, m.address, o.title,
         o.original_value, o.price, o.qty_available, o.offer_date,
         o.pickup_start, o.pickup_end;

-- V2: riwayat pesanan customer lengkap
CREATE VIEW v_customer_order_history AS
SELECT  ord.order_id,
        u.full_name        AS customer_name,
        ord.order_date,
        m.merchant_name,
        o.title            AS blindbox,
        oi.quantity,
        oi.unit_price * oi.quantity AS subtotal,
        pm.payment_method_name,
        pay.payment_status,
        ord.order_status,
        pk.pickup_code,
        pk.pickup_status
FROM    orders ord
JOIN    users u            ON u.user_id = ord.customer_id
JOIN    order_items oi     ON oi.order_id = ord.order_id
JOIN    blindbox_offers o  ON o.offer_id = oi.offer_id
JOIN    merchants m        ON m.merchant_id = o.merchant_id
LEFT JOIN payments pay     ON pay.order_id = ord.order_id
LEFT JOIN payment_methods pm ON pm.payment_method_id = pay.payment_method_id
LEFT JOIN pickups pk       ON pk.order_id = ord.order_id;

-- V3: ringkasan penjualan per merchant (hanya order paid / picked_up / expired)
CREATE VIEW v_merchant_sales_summary AS
SELECT  m.merchant_id,
        m.merchant_name,
        COUNT(DISTINCT s.order_id)                    AS total_orders,
        COALESCE(SUM(s.quantity), 0)                  AS boxes_sold,
        COALESCE(SUM(s.quantity * s.unit_price), 0)   AS total_revenue
FROM    merchants m
LEFT JOIN (
        SELECT o.merchant_id, ord.order_id, oi.quantity, oi.unit_price
        FROM   blindbox_offers o
        JOIN   order_items oi ON oi.offer_id = o.offer_id
        JOIN   orders ord     ON ord.order_id = oi.order_id
        WHERE  ord.order_status IN ('paid','picked_up','expired')
) s ON s.merchant_id = m.merchant_id
GROUP BY m.merchant_id, m.merchant_name;

-- V4: dampak penyelamatan makanan (kg makanan & rupiah yang tidak terbuang)
CREATE VIEW v_food_saved_impact AS
SELECT  m.merchant_id,
        m.merchant_name,
        SUM(oi.quantity)                             AS boxes_saved,
        ROUND(SUM(oi.quantity * o.est_weight_kg), 2) AS food_saved_kg,
        SUM(oi.quantity * o.original_value)          AS original_value_saved,
        SUM(oi.quantity * oi.unit_price)             AS revenue_recovered
FROM    order_items oi
JOIN    orders ord        ON ord.order_id = oi.order_id
JOIN    blindbox_offers o ON o.offer_id = oi.offer_id
JOIN    merchants m       ON m.merchant_id = o.merchant_id
WHERE   ord.order_status IN ('paid','picked_up')
GROUP BY m.merchant_id, m.merchant_name;

-- V5: rating rata-rata tiap merchant
CREATE VIEW v_merchant_ratings AS
SELECT  m.merchant_id,
        m.merchant_name,
        COUNT(r.review_id)         AS total_reviews,
        ROUND(AVG(r.rating), 2)    AS avg_rating
FROM    merchants m
LEFT JOIN blindbox_offers o ON o.merchant_id = m.merchant_id
LEFT JOIN order_items oi    ON oi.offer_id = o.offer_id
LEFT JOIN reviews r         ON r.order_id = oi.order_id
GROUP BY m.merchant_id, m.merchant_name;

-- =====================================================================
-- 4. STORED PROCEDURE
-- =====================================================================
DELIMITER $$

-- SP1: cari blindbox tersedia berdasarkan kota (dan opsional kategori makanan)
CREATE PROCEDURE sp_search_offers (
    IN p_city_id INT,
    IN p_food_category_id INT      -- isi NULL untuk semua kategori
)
BEGIN
    SELECT  o.offer_id, m.merchant_name, o.title, o.price, o.qty_available,
            o.offer_date, o.pickup_start, o.pickup_end
    FROM    blindbox_offers o
    JOIN    merchants m ON m.merchant_id = o.merchant_id
    WHERE   m.city_id = p_city_id
      AND   o.offer_status = 'active'
      AND   o.qty_available > 0
      AND  (p_food_category_id IS NULL OR EXISTS (
                SELECT 1 FROM offer_categories oc
                WHERE oc.offer_id = o.offer_id
                  AND oc.food_category_id = p_food_category_id))
    ORDER BY o.offer_date, o.pickup_start;
END$$

-- SP2: membuat pesanan (order + item + pembayaran + kode pickup + kurangi stok)
CREATE PROCEDURE sp_place_order (
    IN p_customer_id INT,
    IN p_offer_id INT,
    IN p_quantity INT,
    IN p_payment_method_id INT
)
BEGIN
    DECLARE v_available INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_status VARCHAR(20);
    DECLARE v_order_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT qty_available, price, offer_status
      INTO v_available, v_price, v_status
      FROM blindbox_offers
     WHERE offer_id = p_offer_id
       FOR UPDATE;

    IF v_status IS NULL OR v_status <> 'active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Blindbox tidak tersedia';
    END IF;
    IF p_quantity <= 0 OR p_quantity > v_available THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stok blindbox tidak mencukupi';
    END IF;

    INSERT INTO orders (customer_id, order_date, order_status)
    VALUES (p_customer_id, NOW(), 'paid');
    SET v_order_id = LAST_INSERT_ID();

    INSERT INTO order_items (order_id, offer_id, quantity, unit_price)
    VALUES (v_order_id, p_offer_id, p_quantity, v_price);

    INSERT INTO payments (order_id, payment_method_id, amount, payment_status, paid_at)
    VALUES (v_order_id, p_payment_method_id, v_price * p_quantity, 'paid', NOW());

    INSERT INTO pickups (order_id, pickup_code, pickup_status)
    VALUES (v_order_id, CONCAT('AKL-', LPAD(v_order_id, 5, '0')), 'waiting');

    UPDATE blindbox_offers
       SET qty_available = qty_available - p_quantity,
           offer_status  = IF(qty_available - p_quantity = 0, 'sold_out', offer_status)
     WHERE offer_id = p_offer_id;

    COMMIT;

    SELECT v_order_id AS order_id,
           CONCAT('AKL-', LPAD(v_order_id, 5, '0')) AS pickup_code,
           v_price * p_quantity AS total_paid;
END$$

-- SP3: konfirmasi pengambilan oleh merchant (scan / input kode pickup)
CREATE PROCEDURE sp_confirm_pickup (
    IN p_pickup_code VARCHAR(20)
)
BEGIN
    DECLARE v_order_id INT;
    DECLARE v_status VARCHAR(20);

    SELECT order_id, pickup_status INTO v_order_id, v_status
      FROM pickups
     WHERE pickup_code = p_pickup_code;

    IF v_order_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kode pickup tidak ditemukan';
    END IF;
    IF v_status <> 'waiting' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan sudah diambil atau tidak berlaku';
    END IF;

    UPDATE pickups SET pickup_status = 'completed', picked_up_at = NOW()
     WHERE order_id = v_order_id;
    UPDATE orders SET order_status = 'picked_up'
     WHERE order_id = v_order_id;

    SELECT 'Pickup berhasil dikonfirmasi' AS message, v_order_id AS order_id;
END$$

-- SP4: pembatalan pesanan (stok dikembalikan, pembayaran di-refund)
CREATE PROCEDURE sp_cancel_order (
    IN p_order_id INT
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT order_status INTO v_status FROM orders WHERE order_id = p_order_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan tidak ditemukan';
    END IF;
    IF v_status NOT IN ('pending','paid') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan tidak dapat dibatalkan';
    END IF;

    START TRANSACTION;

    UPDATE blindbox_offers o
      JOIN order_items oi ON oi.offer_id = o.offer_id
       SET o.qty_available = o.qty_available + oi.quantity,
           o.offer_status  = IF(o.offer_status = 'sold_out', 'active', o.offer_status)
     WHERE oi.order_id = p_order_id;

    UPDATE orders   SET order_status  = 'cancelled' WHERE order_id = p_order_id;
    UPDATE payments SET payment_status = 'refunded'
     WHERE order_id = p_order_id AND payment_status = 'paid';
    DELETE FROM pickups WHERE order_id = p_order_id;

    COMMIT;

    SELECT 'Pesanan dibatalkan, stok dikembalikan' AS message;
END$$

-- SP5: laporan penjualan merchant per periode
CREATE PROCEDURE sp_merchant_sales_report (
    IN p_merchant_id INT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT  o.offer_date,
            o.title,
            SUM(oi.quantity)                    AS boxes_sold,
            SUM(oi.quantity * oi.unit_price)    AS revenue,
            ROUND(SUM(oi.quantity * o.est_weight_kg), 2) AS food_saved_kg
    FROM    blindbox_offers o
    JOIN    order_items oi ON oi.offer_id = o.offer_id
    JOIN    orders ord     ON ord.order_id = oi.order_id
    WHERE   o.merchant_id = p_merchant_id
      AND   o.offer_date BETWEEN p_start_date AND p_end_date
      AND   ord.order_status IN ('paid','picked_up','expired')
    GROUP BY o.offer_date, o.title
    ORDER BY o.offer_date;
END$$

DELIMITER ;

-- =====================================================================
-- 5. CONTOH PEMANGGILAN (untuk bagian Appendix laporan)
-- =====================================================================
-- SELECT * FROM v_available_offers;
-- SELECT * FROM v_customer_order_history;
-- SELECT * FROM v_merchant_sales_summary;
-- SELECT * FROM v_food_saved_impact;
-- SELECT * FROM v_merchant_ratings;
--
-- CALL sp_search_offers(1, NULL);
-- CALL sp_search_offers(1, 2);
-- CALL sp_place_order(17, 4, 2, 1);
-- CALL sp_confirm_pickup('AKL-00003');
-- CALL sp_cancel_order(6);
-- CALL sp_merchant_sales_report(1, '2026-11-01', '2026-11-30');
