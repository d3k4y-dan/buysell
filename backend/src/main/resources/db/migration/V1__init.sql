CREATE TABLE users (
    id            BIGSERIAL PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(100) NOT NULL,
    phone         VARCHAR(20)  NOT NULL,
    city          VARCHAR(80),
    role          VARCHAR(10)  NOT NULL DEFAULT 'USER' CHECK (role IN ('USER','ADMIN')),
    blocked       BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE categories (
    id   SMALLSERIAL PRIMARY KEY,
    name VARCHAR(60) NOT NULL UNIQUE
);
INSERT INTO categories (name) VALUES
 ('Mobiles'),('Computers'),('Electronics'),('Vehicles'),('Furniture'),
 ('Home Appliances'),('Fashion'),('Books'),('Sports'),('Other');

CREATE TABLE listings (
    id             BIGSERIAL PRIMARY KEY,
    seller_id      BIGINT        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    category_id    SMALLINT      NOT NULL REFERENCES categories(id),
    name           VARCHAR(120)  NOT NULL,
    item_type      VARCHAR(60)   NOT NULL,
    brand          VARCHAR(60),
    item_condition VARCHAR(12)   NOT NULL CHECK (item_condition IN ('NEW','LIKE_NEW','GOOD','FAIR','FOR_PARTS')),
    usage_details  VARCHAR(200),
    description    VARCHAR(2000),
    price          NUMERIC(12,2) NOT NULL CHECK (price >= 0),
    negotiable     BOOLEAN       NOT NULL DEFAULT FALSE,
    city           VARCHAR(80)   NOT NULL,
    contact_phone  VARCHAR(20)   NOT NULL,
    contact_email  VARCHAR(255),
    whatsapp       BOOLEAN       NOT NULL DEFAULT FALSE,
    status         VARCHAR(8)    NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','SOLD','REMOVED')),
    featured       BOOLEAN       NOT NULL DEFAULT FALSE,
    views          BIGINT        NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE INDEX idx_listings_feed   ON listings (status, featured DESC, created_at DESC);
CREATE INDEX idx_listings_seller ON listings (seller_id);
CREATE INDEX idx_listings_cat    ON listings (category_id);

CREATE TABLE listing_images (
    id         BIGSERIAL PRIMARY KEY,
    listing_id BIGINT      NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
    file_name  VARCHAR(80) NOT NULL UNIQUE
);
CREATE INDEX idx_images_listing ON listing_images (listing_id);

CREATE TABLE favorites (
    user_id    BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    listing_id BIGINT      NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, listing_id)
);

CREATE TABLE reports (
    id          BIGSERIAL PRIMARY KEY,
    listing_id  BIGINT       NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
    reporter_id BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reason      VARCHAR(500) NOT NULL,
    resolved    BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (listing_id, reporter_id)
);
