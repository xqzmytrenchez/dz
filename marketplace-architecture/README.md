# Проектирование маркетплейса

**Дисциплина:** «Разработка и тестирование программного обеспечения».

В работе спроектированы база данных маркетплейса, сервисы для покупателей, продавцов, складов и пунктов выдачи, а также контракты API и четыре сценария взаимодействия. [SQL-схема](schema.sql) · [Проверки БД](schema-checks.sql)

## 1. Исходные материалы и допущения

| Иллюстрация | Что задано | Как использовано |
|---|---|---|
| 1. Сущности | 17 названий, поля Product, ProductCard и User, Backend API, два UI, БД и K8s | Все сущности отражены в модели. Массивы связей разложены в таблицы, количество и доступность выводятся из остатков. |
| 2. Сервисы | Три контура APP, Warehouse и PickUp Point | Описаны все блоки, сгруппированные по контурам. Протоколы и контракты предложены для учебного проекта. |
| 3. Запросы | Регистрация, вход, лента из 10 результатов и карточка товара | Для всех четырёх потоков построены диаграммы последовательности, включая данные запросов и обращения к БД. |
| 4. Mind-map | В центре «СБЕР», видны банковские переводы, счета, аналитика и другие функции | Видимая иерархия «приложение → раздел → функция → деталь» использована как образец структуры карты маркетплейса. |

**Каких фрагментов не хватает.** На иллюстрации 1 отсутствуют определения полей остальных 14 сущностей и большинство кардинальностей. Иллюстрация 2 не задаёт протоколы и назначение неоднозначного блока SCAM. На иллюстрации 3 блоки `AlgoSortProducts` и `GeneratingPrice` показаны без алгоритма ранжирования и формулы цены, а `HasReg?` — без исходов ветвления. У иллюстрации 4 обрезаны верхние части ветвей переводов и счетов и левый нижний блок аналитики. Для буквального восстановления дерева необходимы полный кадр иллюстрации 4 и карта маркетплейса, если она была приложена отдельно. Разметки Web / Native в исходном фрагменте нет. Эти пробелы закрыты проектными решениями, описанными ниже.

## 2. Данные и ER-диаграмма

Модель использует PostgreSQL и 32 таблицы. Одна физическая БД обслуживает учебный проект, а владельцы таблиц и доступ к ним определяются границами сервисов. Web и Native работают через общий Backend API. Составные ключи таблиц-связок исключают повторное добавление той же пары.

![ER-диаграмма с таблицами и кардинальностями](diagrams/er.svg)

| Кардинальность | Применение |
|---|---|
| 1:N | Продавец → товары, карточка → изображения, комментарии и отзывы, пользователь → адреса, корзины, заказы и события, ПВЗ → заказы. Внешний ключ в дочерней таблице указывает на родителя. |
| M:N | Товар ↔ тип и категория, товар ↔ склад, корзина ↔ товар, заказ ↔ товар, пользователь ↔ товар в избранном и листе ожидания, пользователь ↔ достижение. Каждая пара представлена отдельной связующей таблицей. |
| 1:0..1 | Пользователь → профиль, кошелёк и роль продавца, товар → карточка. Уникальный FK или FK, одновременно являющийся PK, ограничивает число дочерних записей. |

### Соответствие полей иллюстрации 1

| Сущность | Реализация исходных полей |
|---|---|
| Product | Id → `id`, Name → `name`, BasePrice → `base_price`, ProductType → `product_type_link`, Rate → `rate`, IsAvailable → `product_availability.is_available`, Categories → `product_category`, Desc → `description`, AvailableAmount → `product_availability.available_amount`, IsOriginal → `is_original`, Seller_id → `seller_id`. |
| ProductCard | Id → `id`, Product_Id → `product_id`, Pics → `card_image`, Article → `article`, Comments → `product_comment`, Feedback → `feedback`. |
| User | Id → `id`, Name → `name`, Carts → `cart`, Wallet_ID → обратная связь через `wallet.user_id`, PersonalData → `user_profile`, Address → `user_address`, Avatar → `avatar_url`, Achievements → `user_achievement`, WaitList → `waitlist_item`, Rating → `rating`, BuyingRate → `buying_rate`. |

### Словарь данных

PK — первичный ключ, FK — внешний ключ. Поле с PK обязательно даже без отдельного `NOT NULL`. Если `NOT NULL` или PK отсутствует, допустим NULL. Денежные поля в учебной модели ведутся в рублях. Процент выкупа хранится долей от 0 до 1.


| Таблица | Сущность и назначение |
|---|---|
| `app_user` | User — покупатель и учётная запись |
| `user_profile` | User.PersonalData — персональные данные |
| `user_address` | User.Address — сохранённый адрес |
| `wallet` | Wallet — кошелёк пользователя |
| `seller` | Seller — продавец |
| `product_type` | Product.ProductType — тип товара |
| `category` | Product.Categories — категория каталога |
| `product` | Product — товар продавца |
| `product_type_link` | Связь товаров и типов |
| `product_category` | Связь товаров и категорий |
| `product_card` | ProductCard — публикация и артикул товара |
| `card_image` | ProductCard.Pics — фотографии карточки |
| `product_comment` | Comments — комментарий к карточке |
| `feedback` | Feedback — оценка товара и отзыв |
| `promo` | Promo — скидка на товар |
| `achievement` | User.Achievements — справочник достижений |
| `user_achievement` | Полученное пользователем достижение |
| `waitlist_item` | User.WaitList — подписка на появление товара |
| `favorite` | Favs — избранные товары |
| `cart` | Cart — корзина пользователя |
| `cart_item` | Позиция корзины |
| `warehouse` | Warehouse — склад |
| `warehouse_stock` | Остаток товара на конкретном складе |
| `pickup_point` | PU_Point — пункт выдачи |
| `customer_order` | Order — заказ покупателя |
| `order_item` | Позиция заказа с ценой на момент покупки |
| `payment` | Попытка платежа по заказу |
| `customer_service` | CustomerService — подразделение поддержки |
| `support_ticket` | Support — обращение пользователя |
| `support_message` | Сообщение в обращении |
| `notification` | Notifications — уведомление пользователя |
| `user_event` | UserEvents — событие пользователя |

#### `app_user`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `email` | `text` | `NOT NULL UNIQUE` |
| `password_hash` | `text` | `NOT NULL` |
| `name` | `text` | `NOT NULL` |
| `avatar_url` | `text` | NULL допустим |
| `rating` | `numeric(3,2)` | `CHECK (rating BETWEEN 0 AND 5)` |
| `buying_rate` | `numeric(5,4)` | `CHECK (buying_rate BETWEEN 0 AND 1)` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

#### `user_profile`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `user_id` | `bigint` | `PRIMARY KEY REFERENCES app_user (id)` |
| `full_name` | `text` | NULL допустим |
| `phone` | `text` | NULL допустим |

#### `user_address`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `address_line` | `text` | `NOT NULL` |

#### `wallet`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL UNIQUE REFERENCES app_user (id)` |
| `balance` | `numeric(12,2)` | `NOT NULL DEFAULT 0 CHECK (balance >= 0)` |

#### `seller`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL UNIQUE REFERENCES app_user (id)` |
| `name` | `text` | `NOT NULL` |
| `status` | `text` | `NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','active','disabled'))` |

#### `product_type`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `name` | `text` | `NOT NULL UNIQUE` |

#### `category`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `name` | `text` | `NOT NULL UNIQUE` |

#### `product`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `seller_id` | `bigint` | `NOT NULL REFERENCES seller (id)` |
| `name` | `text` | `NOT NULL` |
| `base_price` | `numeric(12,2)` | `NOT NULL CHECK (base_price >= 0)` |
| `rate` | `numeric(3,2)` | `CHECK (rate BETWEEN 0 AND 5)` |
| `description` | `text` | `NOT NULL DEFAULT ''` |
| `is_original` | `boolean` | `NOT NULL DEFAULT false` |

#### `product_type_link`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `type_id` | `bigint` | `NOT NULL REFERENCES product_type (id)` |

Ограничения таблицы: `PRIMARY KEY (product_id, type_id)`.

#### `product_category`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `category_id` | `bigint` | `NOT NULL REFERENCES category (id)` |

Ограничения таблицы: `PRIMARY KEY (product_id, category_id)`.

#### `product_card`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `product_id` | `bigint` | `NOT NULL UNIQUE REFERENCES product (id)` |
| `article` | `text` | `NOT NULL UNIQUE` |

#### `card_image`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `card_id` | `bigint` | `NOT NULL REFERENCES product_card (id)` |
| `url` | `text` | `NOT NULL` |
| `sort_index` | `integer` | `NOT NULL CHECK (sort_index >= 0)` |

Ограничения таблицы: `UNIQUE (card_id, sort_index)`.

#### `product_comment`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `card_id` | `bigint` | `NOT NULL REFERENCES product_card (id)` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `body` | `text` | `NOT NULL` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

#### `feedback`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `card_id` | `bigint` | `NOT NULL REFERENCES product_card (id)` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `rating` | `smallint` | `NOT NULL CHECK (rating BETWEEN 1 AND 5)` |
| `body` | `text` | `NOT NULL` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `UNIQUE (card_id, user_id)`.

#### `promo`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `code` | `text` | `NOT NULL UNIQUE` |
| `discount_pct` | `numeric(5,2)` | `NOT NULL CHECK (discount_pct > 0 AND discount_pct <= 100)` |
| `starts_at` | `timestamptz` | `NOT NULL` |
| `ends_at` | `timestamptz` | `NOT NULL` |

Ограничения таблицы: `CHECK (ends_at > starts_at)`.

#### `achievement`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `code` | `text` | `NOT NULL UNIQUE` |
| `name` | `text` | `NOT NULL` |

#### `user_achievement`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `achievement_id` | `bigint` | `NOT NULL REFERENCES achievement (id)` |
| `earned_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `PRIMARY KEY (user_id, achievement_id)`.

#### `waitlist_item`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `PRIMARY KEY (user_id, product_id)`.

#### `favorite`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `PRIMARY KEY (user_id, product_id)`.

#### `cart`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `status` | `text` | `NOT NULL DEFAULT 'active' CHECK (status IN ('active','converted','abandoned'))` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

#### `cart_item`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `cart_id` | `bigint` | `NOT NULL REFERENCES cart (id)` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `quantity` | `integer` | `NOT NULL CHECK (quantity > 0)` |

Ограничения таблицы: `PRIMARY KEY (cart_id, product_id)`.

#### `warehouse`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `code` | `text` | `NOT NULL UNIQUE` |
| `name` | `text` | `NOT NULL` |
| `address` | `text` | `NOT NULL` |

#### `warehouse_stock`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `warehouse_id` | `bigint` | `NOT NULL REFERENCES warehouse (id)` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `available_quantity` | `integer` | `NOT NULL DEFAULT 0 CHECK (available_quantity >= 0)` |

Ограничения таблицы: `PRIMARY KEY (warehouse_id, product_id)`.

#### `pickup_point`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `code` | `text` | `NOT NULL UNIQUE` |
| `address` | `text` | `NOT NULL` |
| `is_active` | `boolean` | `NOT NULL DEFAULT true` |

#### `customer_order`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `pickup_point_id` | `bigint` | `NOT NULL REFERENCES pickup_point (id)` |
| `status` | `text` | `NOT NULL DEFAULT 'created' CHECK (status IN ('created','paid','in_transit','ready','issued','cancelled','returned'))` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `UNIQUE (id, user_id)`.

#### `order_item`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `order_id` | `bigint` | `NOT NULL REFERENCES customer_order (id)` |
| `product_id` | `bigint` | `NOT NULL REFERENCES product (id)` |
| `quantity` | `integer` | `NOT NULL CHECK (quantity > 0)` |
| `unit_price` | `numeric(12,2)` | `NOT NULL CHECK (unit_price >= 0)` |

Ограничения таблицы: `PRIMARY KEY (order_id, product_id)`.

#### `payment`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `order_id` | `bigint` | `NOT NULL REFERENCES customer_order (id)` |
| `provider_ref` | `text` | `NOT NULL UNIQUE` |
| `amount` | `numeric(12,2)` | `NOT NULL CHECK (amount >= 0)` |
| `status` | `text` | `NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','succeeded','failed','refunded'))` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

#### `customer_service`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `name` | `text` | `NOT NULL UNIQUE` |

#### `support_ticket`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `service_id` | `bigint` | `NOT NULL REFERENCES customer_service (id)` |
| `order_id` | `bigint` | NULL допустим |
| `subject` | `text` | `NOT NULL` |
| `status` | `text` | `NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','closed'))` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

Ограничения таблицы: `FOREIGN KEY (order_id, user_id) REFERENCES customer_order (id, user_id)`.

#### `support_message`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `ticket_id` | `bigint` | `NOT NULL REFERENCES support_ticket (id)` |
| `author_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `body` | `text` | `NOT NULL` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

#### `notification`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `kind` | `text` | `NOT NULL` |
| `body` | `text` | `NOT NULL` |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |
| `read_at` | `timestamptz` | NULL допустим |

#### `user_event`

| Поле | Тип PostgreSQL | Ограничения и значение по умолчанию |
|---|---|---|
| `id` | `bigint` | `PRIMARY KEY · автоинкремент` |
| `user_id` | `bigint` | `NOT NULL REFERENCES app_user (id)` |
| `product_id` | `bigint` | `REFERENCES product (id)` |
| `kind` | `text` | `NOT NULL` |
| `occurred_at` | `timestamptz` | `NOT NULL DEFAULT now()` |
Выполнить в пустой базе PostgreSQL:

```sh
psql -X -v ON_ERROR_STOP=1 -d marketplace -f schema.sql
psql -X -v ON_ERROR_STOP=1 -d marketplace -f schema-checks.sql
```

[Полный DDL](schema.sql) создаёт все таблицы одной транзакцией, а также представление остатков и индексы для активной корзины, истории событий, остатков и акций. `schema-checks.sql` использует учебные записи и завершает транзакцию откатом. Скрипт проверяет допустимые M:N связи и отклонение дубликатов, осиротевших записей и некорректного количества.

## 3. Схема сервисов

![Сервисы приложения по контурам](diagrams/services.svg)

Backend API в Kubernetes завершает внешний HTTPS и маршрутизирует вызовы. APP обслуживает покупателей и продавцов. Warehouse управляет складскими операциями, а PickUp Point — выдачей и возвратами.

### APP

| Сервис | Назначение |
|---|---|
| AUTH | Регистрирует пользователя, нормализует email и хранит хеш пароля. Проверяет учётные данные при входе и выдаёт токен доступа. |
| Account | Управляет профилем, адресами, достижениями и историей действий. Возвращает Auth идентификатор пользователя, а Recs — разрешённые для рекомендаций события. |
| Seller Account | Управляет профилем и статусом продавца. Через Products продавец публикует товары и изменяет карточки. |
| Products | Ведёт каталог, карточки, фотографии, вопросы и отзывы. Читает доступность и рассчитывает текущую цену с учётом акций. |
| Recs | Ранжирует доступные товары по категориям, которые интересуют покупателя. Также подбирает похожие товары для карточки. |
| Feed | Формирует ответ ленты для клиента. Запрашивает у Recs до десяти товаров и возвращает их в порядке ранжирования. |
| Search | Принимает текст, фильтры и параметры сортировки. Возвращает краткие результаты поиска по каталогу. |
| Chats | Принимает обращения покупателя и сообщения по ним. Маршрутизирует обращения в подразделения поддержки из CustomerService. |
| Favs | Добавляет и удаляет товар в избранном. Возвращает список товаров текущего пользователя. |
| Orders | Создаёт заказ и хранит цены позиций на момент оформления. Принимает события оплаты, перемещения и выдачи, после чего обновляет статус. |
| Cart | Хранит товары и количество в активной корзине. Возвращает Orders снимок позиций при оформлении. |
| Payments | Передаёт запросы оплаты платёжному провайдеру и связывает попытку с заказом. Обрабатывает повторную доставку подтверждений по идентификатору провайдера. |
| Notices | Создаёт уведомления по событиям заказа и доступности товара. Показывает центр уведомлений в обоих клиентах и инициирует мобильные push. |
| Analytics | Собирает показатели покупательских событий и заказов. Формирует агрегаты для продавцов и операционных отчётов. |
| Logistics | Координирует доставку со склада в ПВЗ. Передаёт статусы отправки и прибытия в Orders. |

### Warehouse

| Сервис | Назначение |
|---|---|
| Sorting | Группирует товары и отправления по направлениям. Назначает зону обработки и маршрут комплектации. |
| Processing | Управляет приёмкой, комплектацией и отгрузкой. Согласует завершённые операции с ProductStore. |
| CRM | Ведёт служебные обращения и исключения по складским операциям. Передаёт их ответственным сотрудникам. |
| Workers | Ведёт список сотрудников, роли и назначения. Связывает выполненную операцию с исполнителем. |
| SCAM | В учебном проекте блок принят за модуль контроля аномалий. Помечает расхождения при приёмке или отгрузке и отправляет их на ручную проверку. |
| ProductStore | Ведёт количественные остатки на складе. Обновляет их после подтверждённой операции и публикует события изменения. |
| StoreSystem | Хранит карту зон и ячеек хранения. Предоставляет Processing сведения о месте размещения и отбора товара. |
| Parking | Планирует использование ворот и мест ожидания транспорта. Показывает доступные слоты для приёмки и отгрузки. |
| Schedule | Ведёт график складских смен и операций. Согласует окна обработки с Parking и Processing. |

### PickUp Point (ПВЗ)

| Сервис | Назначение |
|---|---|
| CRM | Регистрирует обращения по выдаче и возвратам. Направляет инциденты сотруднику ПВЗ. |
| SecSystem | Проверяет права сотрудников на операции ПВЗ. Фиксирует выдачу, возврат и иные действия, требующие аудита. |
| ProductStore | Ведёт локальный учёт полученных посылок. Передаёт данные о выбранной посылке в Returned при возврате. |
| Returned | Регистрирует возврат и его причину. Передаёт событие возврата в Orders и данные обратной логистике. |
| Workers | Назначает роли и смены сотрудников пункта выдачи. Передаёт Account сведения для рабочего кабинета. |
| Account | Показывает сотруднику ПВЗ его разрешённые операции и рабочие назначения. Отображает задачи текущей смены. |
| Analytics | Считает выдачи, возвраты и сроки хранения. Формирует операционные показатели пункта. |
| Documents | Формирует документы приёмки и передачи. Связывает документ с операцией ПВЗ и предоставляет его для просмотра. |

Таблицы раздела 2 покрывают каталог, покупателя, заказ, поддержку и основные логистические справочники. Внутренний учёт смен, мест хранения, аудита и документов складов и ПВЗ описан на уровне сервисов. Иллюстрация 1 отдельных сущностей для этих операций не задаёт.

### Протоколы и владение данными

| Поток | Протокол и передаваемые данные |
|---|---|
| Web, Native → Backend API | HTTPS REST с JSON, токен Bearer для защищённых маршрутов. |
| Backend API → сервисы, сервис → сервис | Внутренний HTTPS REST с JSON и идентификацией сервисов. Синхронные чтения и команды передают идентификатор запроса для трассировки. |
| Payments ↔ провайдер | HTTPS / JSON. Провайдер возвращает идентификатор платежа и присылает подписанный webhook о результате. |
| APP ↔ Warehouse ↔ PickUp Point | Синхронная проверка остатков или статуса по HTTPS. События `PaymentCompleted`, `StockChanged`, `OrderArrived`, `OrderIssued` и `ReturnAccepted` передаются асинхронно через брокер по AMQP. Потребители обрабатывают повторы по `eventId`. |
| Сервис → PostgreSQL | PostgreSQL wire protocol с TLS и параметризованным SQL. Auth владеет записью учётной записи, Account читает её публичные поля и ведёт профиль и события. Products читает представление остатков, Warehouse ProductStore изменяет остатки. Recs читает опубликованное представление доступности и каталог с правами только на чтение. |

Пример операционного потока: Cart передаёт Orders позиции, Orders инициирует платеж, Logistics передаёт складскому Processing данные для отгрузки, после прибытия ПВЗ регистрирует выдачу. Orders и Notices получают события и обновляют статус и уведомления. Контур API ниже детализирует Auth, Feed и Products.

### Контракты API

Базовый префикс — `/api/v1`. Запросы с телом используют `Content-Type: application/json`. Для идентификаторов API использует строки из цифр, чтобы значения PostgreSQL `bigint` передавались клиентам без потери точности. Входные текстовые поля обрезаются по краям, кроме пароля. Email приводится к нижнему регистру перед поиском и записью. Ошибки имеют форму `{"error":{"code":"VALIDATION_ERROR","message":"Проверьте поля запроса","requestId":"req-42"}}`. Некорректный JSON или параметры дают `400`, истёкший или недействительный токен — `401`, недоступность обязательной зависимости — `503`.

| Сервис и ресурс | Вход | Успех | Ошибки |
|---|---|---|---|
| Auth · `POST /auth/register` | `email` — корректный email до 254 символов, `password` — 12–128 символов, `name` — 1–100 символов. Все поля обязательны. Маршрут открытый. | `201` · `{"userId":"42"}` | `400 VALIDATION_ERROR`, `409 EMAIL_IN_USE`, `503 DEPENDENCY_UNAVAILABLE`. |
| Auth · `POST /auth/login` | Обязательные `email` и `password` с теми же ограничениями. Маршрут открытый. | `200` · `{"userId":"42","accessToken":"<token>","tokenType":"Bearer","expiresIn":900}` | `400 VALIDATION_ERROR`, `401 INVALID_CREDENTIALS`, `503 DEPENDENCY_UNAVAILABLE`. |
| Feed · `GET /feed` | Токен Bearer обязателен. `limit` — целое от 1 до 10, по умолчанию 10. | `200` · `{"items":[{"productId":"71","name":"Наушники"}]}`. Если подходящих товаров меньше, выдаётся столько, сколько найдено. | `400 VALIDATION_ERROR`, `401 UNAUTHORIZED`, `503 DEPENDENCY_UNAVAILABLE`. |
| Products · `GET /products/{productId}/card` | `productId` — положительный идентификатор. Маршрут доступен анонимно. | `200` · карточка по примеру ниже. | `400 VALIDATION_ERROR`, `404 CARD_NOT_FOUND`, `503 DEPENDENCY_UNAVAILABLE`. |

Пример тела ответа карточки. Списки отзывов и комментариев содержат до пяти последних публикаций каждый, рекомендации — до четырёх идентификаторов. При недоступности Recs поле `recommendationIds` содержит пустой массив.

```json
{
  "productId": "71",
  "article": "AUD-071",
  "name": "Наушники",
  "description": "Беспроводные наушники",
  "price": {"amount": "2700.00", "currency": "RUB"},
  "availableAmount": 12,
  "isAvailable": true,
  "pictures": ["https://example.com/aud-071.jpg"],
  "comments": [{"id": "18", "body": "Поддерживает ли модель multipoint?"}],
  "feedback": [{"id": "25", "rating": 5, "body": "Удобная посадка"}],
  "recommendationIds": ["72", "79"]
}
```

У `register` уникальность защищена ограничением БД и при одновременных запросах. Auth сохраняет хеш Argon2id. У `login` одинаковый публичный ответ при неизвестном email и неверном пароле.

## 4. Последовательности запросов

На схемах сплошная стрелка означает вызов, пунктирная — результат. Диаграммы изображают основные ветви, дополнительные ответы перечислены в контрактах.

### 4.1 Регистрация

![Последовательность регистрации](diagrams/sequence-register.svg)

1. Web или Native передаёт Backend API имя, email и пароль. API направляет запрос Auth.
2. Auth валидирует поля, нормализует email, хеширует пароль и выполняет `INSERT … ON CONFLICT (email) DO NOTHING RETURNING id` в `app_user`.
3. При записи строки клиент получает `201` и `userId`. При конфликте — `409`; проверка `HasReg?` здесь обеспечивается ключом UNIQUE. Ошибка формата даёт `400` до записи в БД.

### 4.2 Вход

![Последовательность входа](diagrams/sequence-login.svg)

1. Клиент передаёт email и пароль. Backend API передаёт их Auth для валидации.
2. Auth выбирает `id, password_hash` из `app_user` по нормализованному email и проверяет пароль.
3. После успеха Auth запрашивает у Account доступный идентификатор профиля, который читается из `app_user`. Auth выдаёт токен на 900 секунд. Если пара email и пароль неверна, клиент получает `401`, и вызов Account пропускается.

### 4.3 Персональная лента

![Последовательность загрузки ленты](diagrams/sequence-feed.svg)

1. Web или Native передаёт токен и `limit`. Backend API проверяет токен и передаёт `userId` в Feed, который вызывает Recs.
2. Recs запрашивает у Account события просмотра, избранного и покупки за 30 суток. Account читает `user_event` и возвращает типы действий с идентификаторами товаров.
3. Recs читает доступные опубликованные товары и их категории. Балл каждой категории равен сумме весов событий по товарам этой категории: просмотр 1, добавление в избранное 2, покупка 3. Балл кандидата равен сумме баллов его категорий. Сортировка — по баллу и рейтингу по убыванию (неоценённые после оценённых), затем по `productId` по возрастанию. При отсутствии истории все баллы равны нулю.
4. Recs возвращает до `limit` карточек предпросмотра. Feed передаёт результаты клиенту в порядке ранжирования.

### 4.4 Карточка товара

![Последовательность загрузки карточки](diagrams/sequence-card.svg)

1. Клиент запрашивает карточку по `productId`. Backend API вызывает Products.
2. Products читает `product`, `product_card`, изображения и представление доступности. Без опубликованной карточки он возвращает `404`.
3. Products читает активные акции, комментарии и отзывы. В любой момент применяется одна максимальная активная скидка. Цена равна `round(base_price × (1 − discount_pct / 100), 2)`. Акция активна на интервале `starts_at ≤ now < ends_at`. Без акции скидка равна нулю.
4. Products запрашивает у Recs до четырёх других доступных опубликованных товаров. Recs выбирает товары по числу общих категорий, затем по рейтингу и ID. Products собирает ответ с ценой и рекомендациями и возвращает `200`.

## 5. Mind-map приложения

![Дерево функций маркетплейса с платформами](diagrams/mind-map.svg)

W — Web. N — UI Native. W/N — обе версии. Операционные кабинеты продавца, склада и ПВЗ реализуются в Web. В Native выделены мобильные push, сканирование товара камерой и показ офлайн-кода получения. Код выдан заранее и отображается без сети, а погашается на стороне ПВЗ после серверной проверки.

| Крупный узел | Функции и назначение |
|---|---|
| Вход и профиль | Пользователь регистрируется, входит, управляет адресами, достижениями и листом ожидания. Одинаковые данные доступны в Web и Native. |
| Каталог и лента | Покупатель открывает ленту, ищет товары, смотрит карточки и управляет избранным. Native дополняет поиск сканированием товара камерой. |
| Покупка | Покупатель редактирует корзину, выбирает ПВЗ и проводит оплату. История заказов позволяет узнать статус выдачи или начать возврат. |
| Поддержка и уведомления | В обоих клиентах доступны чат и центр уведомлений. В Native дополнительно приходят push. |
| Продавец | В Web продавец публикует карточки, задаёт цену, запускает акции и смотрит отчёты. |
| Склад | В Web сотрудники проводят приёмку, сортировку, комплектацию и отгрузку. Операции изменяют остатки в ProductStore. |
| Пункт выдачи | Сотрудник в Web принимает и выдаёт посылки, оформляет возвраты и документы. Покупатель показывает код получения в Web или Native; офлайн-показ доступен в Native. |

## 6. Проверка решения

| Проверка | Ожидаемый результат |
|---|---|
| Две регистрации с одинаковым нормализованным email | Одна строка в `app_user`; успешный запрос получает `201`, конфликтующий — `409`. |
| Вход с неверным паролем или неизвестным email | Оба запроса получают одинаковую внешнюю ошибку `401 INVALID_CREDENTIALS`. |
| Запрос ленты с `limit=11` | `400 VALIDATION_ERROR`. При допустимом лимите ответ содержит не больше десяти уникальных доступных товаров. |
| Неперсональная лента пользователя без событий | Применяется сортировка по рейтингу и ID с баллом категорий, равным нулю. |
| Нет опубликованной карточки | `404 CARD_NOT_FOUND`. |
| Цена 3000 ₽, активные скидки 5% и 10% | Карточка возвращает 2700 ₽. Цена уже созданного заказа берётся из `order_item.unit_price`. |
| Повтор пары товар–категория или товара в корзине | БД отклоняет повтор из-за составного PK. |
| Неизвестный пользователь, отрицательный остаток, вторая активная корзина | БД отклоняет ошибочную запись по FK, CHECK или частичному уникальному индексу соответственно. |

Проверки API в таблице сформулированы как приёмочные сценарии для будущей реализации сервисов. Исполняемый артефакт данной работы — схема БД и её SQL-проверки.

SQL-файлы сверены между собой и с диаграммой. Выполнение проверок на сервере PostgreSQL и прогон API-сценариев остаются этапом реализации.
