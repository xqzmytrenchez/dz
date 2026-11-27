BEGIN;

CREATE TABLE app_user (
    id bigserial PRIMARY KEY,
    email text NOT NULL UNIQUE,
    password_hash text NOT NULL,
    name text NOT NULL,
    avatar_url text,
    rating numeric(3,2) CHECK (rating BETWEEN 0 AND 5),
    buying_rate numeric(5,4) CHECK (buying_rate BETWEEN 0 AND 1),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE user_profile (
    user_id bigint PRIMARY KEY REFERENCES app_user (id),
    full_name text,
    phone text
);

CREATE TABLE user_address (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    address_line text NOT NULL
);

CREATE TABLE wallet (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL UNIQUE REFERENCES app_user (id),
    balance numeric(12,2) NOT NULL DEFAULT 0 CHECK (balance >= 0)
);

CREATE TABLE seller (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL UNIQUE REFERENCES app_user (id),
    name text NOT NULL,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','active','disabled'))
);

CREATE TABLE product_type (
    id bigserial PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE category (
    id bigserial PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE product (
    id bigserial PRIMARY KEY,
    seller_id bigint NOT NULL REFERENCES seller (id),
    name text NOT NULL,
    base_price numeric(12,2) NOT NULL CHECK (base_price >= 0),
    rate numeric(3,2) CHECK (rate BETWEEN 0 AND 5),
    description text NOT NULL DEFAULT '',
    is_original boolean NOT NULL DEFAULT false
);

CREATE TABLE product_type_link (
    product_id bigint NOT NULL REFERENCES product (id),
    type_id bigint NOT NULL REFERENCES product_type (id),
    PRIMARY KEY (product_id, type_id)
);

CREATE TABLE product_category (
    product_id bigint NOT NULL REFERENCES product (id),
    category_id bigint NOT NULL REFERENCES category (id),
    PRIMARY KEY (product_id, category_id)
);

CREATE TABLE product_card (
    id bigserial PRIMARY KEY,
    product_id bigint NOT NULL UNIQUE REFERENCES product (id),
    article text NOT NULL UNIQUE
);

CREATE TABLE card_image (
    id bigserial PRIMARY KEY,
    card_id bigint NOT NULL REFERENCES product_card (id),
    url text NOT NULL,
    sort_index integer NOT NULL CHECK (sort_index >= 0),
    UNIQUE (card_id, sort_index)
);

CREATE TABLE product_comment (
    id bigserial PRIMARY KEY,
    card_id bigint NOT NULL REFERENCES product_card (id),
    user_id bigint NOT NULL REFERENCES app_user (id),
    body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE feedback (
    id bigserial PRIMARY KEY,
    card_id bigint NOT NULL REFERENCES product_card (id),
    user_id bigint NOT NULL REFERENCES app_user (id),
    rating smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
    body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (card_id, user_id)
);

CREATE TABLE promo (
    id bigserial PRIMARY KEY,
    product_id bigint NOT NULL REFERENCES product (id),
    code text NOT NULL UNIQUE,
    discount_pct numeric(5,2) NOT NULL CHECK (discount_pct > 0 AND discount_pct <= 100),
    starts_at timestamptz NOT NULL,
    ends_at timestamptz NOT NULL,
    CHECK (ends_at > starts_at)
);

CREATE TABLE achievement (
    id bigserial PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL
);

CREATE TABLE user_achievement (
    user_id bigint NOT NULL REFERENCES app_user (id),
    achievement_id bigint NOT NULL REFERENCES achievement (id),
    earned_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, achievement_id)
);

CREATE TABLE waitlist_item (
    user_id bigint NOT NULL REFERENCES app_user (id),
    product_id bigint NOT NULL REFERENCES product (id),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, product_id)
);

CREATE TABLE favorite (
    user_id bigint NOT NULL REFERENCES app_user (id),
    product_id bigint NOT NULL REFERENCES product (id),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, product_id)
);

CREATE TABLE cart (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','converted','abandoned')),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE cart_item (
    cart_id bigint NOT NULL REFERENCES cart (id),
    product_id bigint NOT NULL REFERENCES product (id),
    quantity integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (cart_id, product_id)
);

CREATE TABLE warehouse (
    id bigserial PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL,
    address text NOT NULL
);

CREATE TABLE warehouse_stock (
    warehouse_id bigint NOT NULL REFERENCES warehouse (id),
    product_id bigint NOT NULL REFERENCES product (id),
    available_quantity integer NOT NULL DEFAULT 0 CHECK (available_quantity >= 0),
    PRIMARY KEY (warehouse_id, product_id)
);

CREATE TABLE pickup_point (
    id bigserial PRIMARY KEY,
    code text NOT NULL UNIQUE,
    address text NOT NULL,
    is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE customer_order (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    pickup_point_id bigint NOT NULL REFERENCES pickup_point (id),
    status text NOT NULL DEFAULT 'created' CHECK (status IN ('created','paid','in_transit','ready','issued','cancelled','returned')),
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (id, user_id)
);

CREATE TABLE order_item (
    order_id bigint NOT NULL REFERENCES customer_order (id),
    product_id bigint NOT NULL REFERENCES product (id),
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(12,2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, product_id)
);

CREATE TABLE payment (
    id bigserial PRIMARY KEY,
    order_id bigint NOT NULL REFERENCES customer_order (id),
    provider_ref text NOT NULL UNIQUE,
    amount numeric(12,2) NOT NULL CHECK (amount >= 0),
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','succeeded','failed','refunded')),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE customer_service (
    id bigserial PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE support_ticket (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    service_id bigint NOT NULL REFERENCES customer_service (id),
    order_id bigint,
    subject text NOT NULL,
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','closed')),
    created_at timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (order_id, user_id) REFERENCES customer_order (id, user_id)
);

CREATE TABLE support_message (
    id bigserial PRIMARY KEY,
    ticket_id bigint NOT NULL REFERENCES support_ticket (id),
    author_id bigint NOT NULL REFERENCES app_user (id),
    body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE notification (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    kind text NOT NULL,
    body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    read_at timestamptz
);

CREATE TABLE user_event (
    id bigserial PRIMARY KEY,
    user_id bigint NOT NULL REFERENCES app_user (id),
    product_id bigint REFERENCES product (id),
    kind text NOT NULL,
    occurred_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX cart_one_active_per_user
    ON cart (user_id) WHERE status = 'active';

CREATE INDEX user_event_history ON user_event (user_id, occurred_at DESC);
CREATE INDEX warehouse_stock_product ON warehouse_stock (product_id);
CREATE INDEX promo_product_period ON promo (product_id, starts_at, ends_at);

CREATE VIEW product_availability AS
SELECT p.id AS product_id,
       COALESCE(SUM(s.available_quantity), 0)::bigint AS available_amount,
       COALESCE(SUM(s.available_quantity), 0) > 0 AS is_available
FROM product p
LEFT JOIN warehouse_stock s ON s.product_id = p.id
GROUP BY p.id;

COMMIT;
