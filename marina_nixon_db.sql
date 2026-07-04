-- ============================================================
--  MARINA NIXON CLOTHING — Complete Database Schema
--  Database: MySQL 5.7+ / MariaDB
--  Tool:     XAMPP phpMyAdmin
--  Created:  2026
-- ============================================================

CREATE DATABASE IF NOT EXISTS marina_nixon_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE marina_nixon_db;

-- ============================================================
--  DOMAIN 1: USERS & AUTH
-- ============================================================

CREATE TABLE users (
  id            CHAR(36)        NOT NULL DEFAULT (UUID()),
  full_name     VARCHAR(100)    NOT NULL,
  email         VARCHAR(255)    NOT NULL,
  phone         VARCHAR(20)         NULL,
  password_hash TEXT            NOT NULL,
  role          ENUM('customer','admin') NOT NULL DEFAULT 'customer',
  is_verified   TINYINT(1)      NOT NULL DEFAULT 0,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email),
  KEY idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Customer and admin accounts';


CREATE TABLE addresses (
  id           CHAR(36)     NOT NULL DEFAULT (UUID()),
  user_id      CHAR(36)     NOT NULL,
  label        VARCHAR(50)      NULL COMMENT 'Home, Work, etc.',
  street       TEXT         NOT NULL,
  city         VARCHAR(100) NOT NULL,
  region       ENUM(
    'Greater Accra','Ashanti','Central','Eastern',
    'Western','Northern','Volta','Upper East',
    'Upper West','Bono','Ahafo','Bono East',
    'Oti','Savannah','North East','Western North'
  ) NOT NULL DEFAULT 'Greater Accra',
  delivery_notes TEXT           NULL,
  is_default   TINYINT(1)   NOT NULL DEFAULT 0,
  created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_addresses_user (user_id),
  CONSTRAINT fk_addresses_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Delivery addresses per user';


-- ============================================================
--  DOMAIN 2: PRODUCTS & CATALOGUE
-- ============================================================

CREATE TABLE categories (
  id            CHAR(36)     NOT NULL DEFAULT (UUID()),
  name          VARCHAR(100) NOT NULL,
  slug          VARCHAR(150) NOT NULL COMMENT 'evening, casual, heritage, men, new, sale',
  gender        ENUM('men','women','unisex') NOT NULL DEFAULT 'women',
  display_order INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categories_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Product categories / collections';


CREATE TABLE products (
  id            CHAR(36)        NOT NULL DEFAULT (UUID()),
  category_id   CHAR(36)        NOT NULL,
  name          VARCHAR(150)    NOT NULL,
  slug          VARCHAR(200)    NOT NULL,
  description   TEXT                NULL,
  base_price    DECIMAL(10,2)   NOT NULL,
  old_price     DECIMAL(10,2)       NULL COMMENT 'Original price before sale',
  badge         ENUM('new','sale','best') NULL,
  avg_rating    DECIMAL(3,2)    NOT NULL DEFAULT 0.00,
  is_active     TINYINT(1)      NOT NULL DEFAULT 1,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_products_slug (slug),
  KEY idx_products_category (category_id),
  KEY idx_products_badge (badge),
  KEY idx_products_active (is_active),
  CONSTRAINT fk_products_category
    FOREIGN KEY (category_id) REFERENCES categories(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Main product catalogue';


CREATE TABLE product_variants (
  id             CHAR(36)       NOT NULL DEFAULT (UUID()),
  product_id     CHAR(36)       NOT NULL,
  size           VARCHAR(10)    NOT NULL COMMENT 'XS, S, M, L, XL, XXL',
  color          VARCHAR(50)        NULL,
  sku            VARCHAR(100)   NOT NULL,
  price_override DECIMAL(10,2)      NULL COMMENT 'If NULL, use products.base_price',
  stock_qty      INT            NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_variants_sku (sku),
  KEY idx_variants_product (product_id),
  CONSTRAINT fk_variants_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Size/colour combinations per product';


CREATE TABLE product_images (
  id            CHAR(36)     NOT NULL DEFAULT (UUID()),
  product_id    CHAR(36)     NOT NULL,
  image_url     TEXT         NOT NULL,
  alt_text      VARCHAR(255)     NULL,
  is_primary    TINYINT(1)   NOT NULL DEFAULT 0,
  display_order INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_images_product (product_id),
  CONSTRAINT fk_images_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Product photography per item';


-- ============================================================
--  DOMAIN 3: PROMOTIONS
-- ============================================================

CREATE TABLE promo_codes (
  id               CHAR(36)       NOT NULL DEFAULT (UUID()),
  code             VARCHAR(50)    NOT NULL COMMENT 'e.g. NIXON10',
  discount_type    ENUM('percent','fixed') NOT NULL DEFAULT 'percent',
  discount_value   DECIMAL(10,2)  NOT NULL,
  min_order_amount DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
  usage_limit      INT                NULL COMMENT 'NULL = unlimited',
  used_count       INT            NOT NULL DEFAULT 0,
  expires_at       TIMESTAMP          NULL,
  is_active        TINYINT(1)     NOT NULL DEFAULT 1,
  created_at       TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_promo_code (code),
  KEY idx_promo_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Discount and promotional codes';


-- ============================================================
--  DOMAIN 4: ORDERS & CART
-- ============================================================

CREATE TABLE orders (
  id              CHAR(36)       NOT NULL DEFAULT (UUID()),
  user_id         CHAR(36)       NOT NULL,
  address_id      CHAR(36)       NOT NULL,
  promo_id        CHAR(36)           NULL,
  reference       VARCHAR(20)    NOT NULL COMMENT 'MN-YYYY-XXXX format',
  status          ENUM(
    'pending','processing','shipped','delivered','cancelled'
  ) NOT NULL DEFAULT 'pending',
  subtotal        DECIMAL(10,2)  NOT NULL,
  discount_amount DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
  delivery_fee    DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
  total           DECIMAL(10,2)  NOT NULL,
  delivery_method ENUM('standard','express','pickup') NOT NULL DEFAULT 'standard',
  notes           TEXT               NULL,
  created_at      TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_orders_reference (reference),
  KEY idx_orders_user (user_id),
  KEY idx_orders_status (status),
  KEY idx_orders_created (created_at),
  CONSTRAINT fk_orders_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_orders_address
    FOREIGN KEY (address_id) REFERENCES addresses(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_orders_promo
    FOREIGN KEY (promo_id) REFERENCES promo_codes(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Customer orders';


CREATE TABLE order_items (
  id          CHAR(36)      NOT NULL DEFAULT (UUID()),
  order_id    CHAR(36)      NOT NULL,
  variant_id  CHAR(36)      NOT NULL,
  quantity    INT           NOT NULL DEFAULT 1,
  unit_price  DECIMAL(10,2) NOT NULL COMMENT 'Price snapshot at time of purchase',
  line_total  DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id),
  KEY idx_order_items_order (order_id),
  KEY idx_order_items_variant (variant_id),
  CONSTRAINT fk_items_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_items_variant
    FOREIGN KEY (variant_id) REFERENCES product_variants(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Line items within an order';


CREATE TABLE payments (
  id              CHAR(36)      NOT NULL DEFAULT (UUID()),
  order_id        CHAR(36)      NOT NULL,
  method          ENUM('momo','mtn','visa','cash') NOT NULL,
  status          ENUM('pending','paid','failed')  NOT NULL DEFAULT 'pending',
  amount          DECIMAL(10,2) NOT NULL,
  account_name    VARCHAR(150)      NULL COMMENT 'MoMo/MTN registered name',
  account_number  VARCHAR(20)       NULL COMMENT 'MoMo/MTN number',
  transaction_ref VARCHAR(200)      NULL COMMENT 'Payment gateway reference',
  paid_at         TIMESTAMP         NULL,
  created_at      TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_payments_order (order_id),
  KEY idx_payments_status (status),
  CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Payment records — MoMo, MTN, Visa, Cash';


-- ============================================================
--  DOMAIN 5: WISHLIST, REVIEWS & NEWSLETTER
-- ============================================================

CREATE TABLE wishlists (
  id         CHAR(36)   NOT NULL DEFAULT (UUID()),
  user_id    CHAR(36)   NOT NULL,
  product_id CHAR(36)   NOT NULL,
  added_at   TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_wishlist (user_id, product_id),
  KEY idx_wishlist_user (user_id),
  CONSTRAINT fk_wishlist_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_wishlist_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Saved / favourited products per user';


CREATE TABLE reviews (
  id         CHAR(36)    NOT NULL DEFAULT (UUID()),
  user_id    CHAR(36)    NOT NULL,
  product_id CHAR(36)    NOT NULL,
  rating     TINYINT     NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment    TEXT            NULL,
  is_visible TINYINT(1)  NOT NULL DEFAULT 1,
  created_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_reviews (user_id, product_id),
  KEY idx_reviews_product (product_id),
  CONSTRAINT fk_reviews_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_reviews_product
    FOREIGN KEY (product_id) REFERENCES products(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Customer product reviews and star ratings';


CREATE TABLE order_tracking (
  id          CHAR(36)     NOT NULL DEFAULT (UUID()),
  order_id    CHAR(36)     NOT NULL,
  status      ENUM(
    'order_placed','confirmed','processing',
    'in_transit','out_for_delivery','delivered','cancelled'
  ) NOT NULL,
  note        VARCHAR(255)     NULL COMMENT 'e.g. Arrived at Accra hub',
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_tracking_order (order_id),
  CONSTRAINT fk_tracking_order
    FOREIGN KEY (order_id) REFERENCES orders(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Order status history for tracking page';


CREATE TABLE newsletter_subscribers (
  id           CHAR(36)     NOT NULL DEFAULT (UUID()),
  email        VARCHAR(255) NOT NULL,
  is_active    TINYINT(1)   NOT NULL DEFAULT 1,
  subscribed_at TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_newsletter_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Newsletter / inner circle email list';


-- ============================================================
--  SEED DATA — Categories
-- ============================================================

INSERT INTO categories (id, name, slug, gender, display_order) VALUES
  (UUID(), 'Evening Wear',   'evening',  'women',  1),
  (UUID(), 'Casual Luxe',    'casual',   'women',  2),
  (UUID(), 'Heritage Line',  'heritage', 'women',  3),
  (UUID(), 'New Arrivals',   'new',      'women',  4),
  (UUID(), "Men's Collection",'men',     'men',    5),
  (UUID(), 'Sale',           'sale',     'unisex', 6);


-- ============================================================
--  SEED DATA — Promo Codes
-- ============================================================

INSERT INTO promo_codes
  (id, code, discount_type, discount_value, min_order_amount, usage_limit, is_active)
VALUES
  (UUID(), 'NIXON10',   'percent', 10.00, 0.00,   NULL, 1),
  (UUID(), 'WELCOME20', 'percent', 20.00, 200.00, 100,  1),
  (UUID(), 'FREESHIP',  'fixed',   30.00, 300.00, 500,  1);


-- ============================================================
--  SEED DATA — Admin user (password: Admin@1234)
--  Replace password_hash with a proper bcrypt hash in production
-- ============================================================

INSERT INTO users (id, full_name, email, phone, password_hash, role, is_verified)
VALUES (
  UUID(),
  'Marina Nixon Admin',
  'admin@marinanixon.com',
  '+233000000000',
  '$2y$10$placeholder_replace_with_real_bcrypt_hash',
  'admin',
  1
);

