-- Запускать после schema.sql. Пробные данные откатываются.
BEGIN;

DO $test$
DECLARE
    buyer bigint;
    other_buyer bigint;
    merchant bigint;
    item_a bigint;
    item_b bigint;
    cat bigint;
    basket bigint;
    depot bigint;
    target_point bigint;
    purchase bigint;
    team bigint;
    stock_total bigint;
BEGIN
    INSERT INTO app_user (email, password_hash, name)
    VALUES ('buyer@example.invalid', 'fixture', 'Покупатель') RETURNING id INTO buyer;
    INSERT INTO app_user (email, password_hash, name)
    VALUES ('seller@example.invalid', 'fixture', 'Продавец') RETURNING id INTO other_buyer;
    INSERT INTO seller (user_id, name) VALUES (other_buyer, 'Магазин') RETURNING id INTO merchant;
    INSERT INTO product (seller_id, name, base_price)
    VALUES (merchant, 'Наушники', 3000) RETURNING id INTO item_a;
    INSERT INTO product (seller_id, name, base_price)
    VALUES (merchant, 'Колонка', 4000) RETURNING id INTO item_b;
    INSERT INTO category (name) VALUES ('Аудио') RETURNING id INTO cat;
    INSERT INTO product_category (product_id, category_id) VALUES (item_a, cat), (item_b, cat);
    INSERT INTO category (name) VALUES ('Аксессуары') RETURNING id INTO cat;
    INSERT INTO product_category (product_id, category_id) VALUES (item_a, cat);
    INSERT INTO cart (user_id) VALUES (buyer) RETURNING id INTO basket;
    INSERT INTO cart_item VALUES (basket, item_a, 2), (basket, item_b, 1);
    INSERT INTO warehouse (code, name, address)
    VALUES ('W-T1', 'Склад', 'Учебный адрес') RETURNING id INTO depot;
    INSERT INTO warehouse_stock VALUES (depot, item_a, 3);
    SELECT available_amount INTO stock_total FROM product_availability WHERE product_id = item_a;
    IF stock_total IS DISTINCT FROM 3 THEN
        RAISE EXCEPTION 'Ожидался суммарный остаток 3, получено %', stock_total;
    END IF;
    IF (SELECT is_available FROM product_availability WHERE product_id = item_b) IS DISTINCT FROM false THEN
        RAISE EXCEPTION 'Товар без остатков должен считаться недоступным';
    END IF;

    BEGIN
        INSERT INTO app_user (email, password_hash, name)
        VALUES ('buyer@example.invalid', 'fixture', 'Дубликат');
        RAISE EXCEPTION 'Принят повторный email';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO product_category (product_id, category_id) VALUES (item_a, cat);
        RAISE EXCEPTION 'Принят повтор пары товар–категория';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO cart_item VALUES (basket, item_a, 1);
        RAISE EXCEPTION 'Принят повтор товара в корзине';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO cart (user_id) VALUES (buyer);
        RAISE EXCEPTION 'Создана вторая активная корзина';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO cart (user_id) VALUES (-1);
        RAISE EXCEPTION 'Создана корзина с неизвестным пользователем';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        UPDATE warehouse_stock SET available_quantity = -1
        WHERE warehouse_id = depot AND product_id = item_a;
        RAISE EXCEPTION 'Принят отрицательный остаток';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    INSERT INTO pickup_point (code, address)
    VALUES ('P-T1', 'Учебный адрес') RETURNING id INTO target_point;
    INSERT INTO customer_order (user_id, pickup_point_id)
    VALUES (buyer, target_point) RETURNING id INTO purchase;
    INSERT INTO customer_service (name) VALUES ('Общая поддержка') RETURNING id INTO team;
    INSERT INTO support_ticket (user_id, service_id, order_id, subject)
    VALUES (buyer, team, purchase, 'Проверка связи');

    BEGIN
        INSERT INTO support_ticket (user_id, service_id, order_id, subject)
        VALUES (other_buyer, team, purchase, 'Чужой заказ');
        RAISE EXCEPTION 'Обращение связано с чужим заказом';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    RAISE NOTICE 'Проверки ограничений и остатков пройдены';
END;
$test$;

ROLLBACK;
