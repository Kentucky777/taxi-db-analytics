DROP TABLE IF EXISTS ratings CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS cars CASCADE;
DROP TABLE IF EXISTS clients CASCADE;
DROP TABLE IF EXISTS drivers CASCADE;
DROP TABLE IF EXISTS tariffs CASCADE;


-- 1. СОЗДАНИЕ ТАБЛИЦ И ЗАВИСИМОСТЕЙ (DDL)

-- 1. Тарифы
CREATE TABLE tariffs (
    tariff_id SERIAL PRIMARY KEY,
    name VARCHAR(20) UNIQUE NOT NULL,
    base_price NUMERIC(10, 2) NOT NULL CHECK (base_price >= 0),
    price_per_km NUMERIC(10, 2) NOT NULL CHECK (price_per_km >= 0),
    price_per_min NUMERIC(10, 2) NOT NULL CHECK (price_per_min >= 0)
);

-- 2. Водители
CREATE TABLE drivers (
    driver_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) UNIQUE NOT NULL,
    hire_date DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 3. Автомобили (1 машина закреплена за 1 водителем и привязана к тарифу)
CREATE TABLE cars (
    car_id SERIAL PRIMARY KEY,
    driver_id INT UNIQUE NOT NULL REFERENCES drivers(driver_id) ON DELETE CASCADE,
    tariff_id INT NOT NULL REFERENCES tariffs(tariff_id) ON DELETE RESTRICT,
    brand VARCHAR(50) NOT NULL,
    model VARCHAR(50) NOT NULL,
    color VARCHAR(30) NOT NULL,
    manufacture_year INT NOT NULL CHECK (manufacture_year >= 2000 AND manufacture_year <= EXTRACT(YEAR FROM CURRENT_DATE))
);

-- 4. Клиенты
CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE
);

-- 5. Заказы
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    client_id INT NOT NULL REFERENCES clients(client_id) ON DELETE RESTRICT,
    driver_id INT REFERENCES drivers(driver_id) ON DELETE SET NULL,
    tariff_id INT NOT NULL REFERENCES tariffs(tariff_id) ON DELETE RESTRICT,
    pickup_address VARCHAR(255) NOT NULL,
    dropoff_address VARCHAR(255) NOT NULL,
    distance_km NUMERIC(6, 2) NOT NULL CHECK (distance_km > 0),
    duration_min INT NOT NULL CHECK (duration_min > 0),
    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'created'
        CHECK (status IN ('created', 'accepted', 'in_progress', 'completed', 'cancelled')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP
);

-- 6. Оплата (связь 1:1 с заказом)
CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    order_id INT UNIQUE NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    amount NUMERIC(10, 2) NOT NULL CHECK (amount >= 0),
    payment_method VARCHAR(20) NOT NULL
        CHECK (payment_method IN ('card', 'cash', 'sbp')),
    status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'paid', 'refunded')),
    paid_at TIMESTAMP
);

-- 7. Рейтинг / оценки поездок (связь 1:1 с заказом, оценивает только клиент)
CREATE TABLE ratings (
    rating_id SERIAL PRIMARY KEY,
    order_id INT UNIQUE NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    client_id INT NOT NULL REFERENCES clients(client_id) ON DELETE CASCADE,
    driver_id INT NOT NULL REFERENCES drivers(driver_id) ON DELETE CASCADE,
    score SMALLINT NOT NULL CHECK (score BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- 2. ЗАПОЛНЕНИЕ ТАБЛИЦ ТЕСТОВЫМИ ДАННЫМИ (DML)


-- 2.1. Тарифы
INSERT INTO tariffs (name, base_price, price_per_km, price_per_min) VALUES
('Эконом', 99.00, 14.00, 5.00),
('Комфорт', 149.00, 19.00, 7.00),
('Комфорт+', 219.00, 25.00, 9.00),
('Бизнес', 399.00, 40.00, 14.00);

-- 2.2. Водители
INSERT INTO drivers (full_name, phone, hire_date) VALUES
('Соколов Алексей Владимирович', '+79139011122', '2022-04-15'),
('Морозов Дмитрий Сергеевич', '+79139023344', '2023-08-20'),
('Волков Игорь Андреевич', '+79139035566', '2021-11-10'),
('Лебедев Артём Николаевич', '+79139047788', '2024-02-05'),
('Козлов Максим Олегович', '+79139059900', '2023-01-18'),
('Новиков Павел Викторович', '+79139061234', '2026-11-28');

-- 2.3. Автомобили
INSERT INTO cars (driver_id, tariff_id, brand, model, color, manufacture_year) VALUES
(1, 1, 'Hyundai', 'Solaris', 'Белый', 2019),
(2, 1, 'Kia', 'Rio', 'Серый', 2020),
(3, 2, 'Skoda', 'Octavia', 'Чёрный', 2021),
(4, 3, 'Toyota', 'Camry', 'Белый', 2022),
(5, 4, 'Mercedes-Benz', 'E-Class', 'Чёрный', 2024),
(6, 2, 'Volkswagen', 'Polo', 'Синий', 2021);

-- 2.4. Клиенты
INSERT INTO clients (full_name, phone, email) VALUES
('Смирнова Анна Дмитриевна', '+79231112233', 'anna.smirnova@mail.ru'),
('Кузнецов Иван Петрович', '+79232223344', 'ivan.kuznetsov@yandex.ru'),
('Попова Елена Александровна', '+79233334455', NULL),
('Васильев Сергей Михайлович', '+79234445566', 's.vasiliev@gmail.com'),
('Петрова Ольга Игоревна', '+79235556677', NULL),
('Фёдоров Денис Романович', '+79236667788', 'fedorov.denis@bk.ru');

-- 2.5. Заказы
INSERT INTO orders (client_id, driver_id, tariff_id, pickup_address, dropoff_address, distance_km, duration_min, price, status, created_at, completed_at) VALUES
(1, 1, 1, 'ул. Ленина, 12', 'Аэропорт Толмачёво', 18.50, 32, 518.00, 'completed', '2026-10-05 08:10:00', '2026-10-05 08:42:00'),
(2, 3, 2, 'Красный проспект, 50', 'ул. Восход, 15', 6.20, 15, 371.80, 'completed', '2026-10-12 13:20:00', '2026-10-12 13:35:00'),
(3, 1, 1, 'пл. Карла Маркса, 7', 'ул. Немировича-Данченко, 142', 4.50, 12, 222.00, 'completed', '2026-10-18 17:45:00', '2026-10-18 17:57:00'),
(4, 4, 3, 'ул. Гоголя, 38', 'Аэропорт Толмачёво', 21.00, 38, 1086.00, 'completed', '2026-11-02 06:15:00', '2026-11-02 06:53:00'),
(1, 5, 4, 'Вокзал Новосибирск-Главный', 'Красный проспект, 25', 3.80, 11, 705.00, 'completed', '2026-11-07 19:00:00', '2026-11-07 19:11:00'),
(5, 2, 1, 'ул. Дуси Ковальчук, 179', 'ул. Ленина, 21', 5.40, 16, 254.60, 'completed', '2026-11-11 09:30:00', '2026-11-11 09:46:00'),
(2, 3, 2, 'ул. Большевистская, 101', 'пл. Карла Маркса, 2', 8.00, 20, 441.00, 'completed', '2026-11-15 15:10:00', '2026-11-15 15:30:00'),
(3, 2, 1, 'ул. Кирова, 82', 'ул. Бориса Богаткова, 201', 4.00, 10, 205.00, 'cancelled', '2026-11-19 11:05:00', NULL),
(4, 1, 1, 'пр-т Дзержинского, 14', 'Вокзал Новосибирск-Главный', 7.50, 19, 299.00, 'completed', '2026-11-22 14:00:00', '2026-11-22 14:19:00'),
(1, 4, 3, 'Красный проспект, 86', 'ул. Пирогова, 2', 29.50, 45, 1361.50, 'completed', '2026-11-25 10:20:00', '2026-11-25 11:05:00'),
(5, 3, 2, 'ул. Ватутина, 107', 'ул. Ленина, 3', 9.20, 24, 491.80, 'completed', '2026-11-29 18:10:00', '2026-11-29 18:34:00'),
(2, 5, 4, 'Аэропорт Толмачёво', 'ул. Орджоникидзе, 31', 19.20, 34, 1643.00, 'completed', '2026-12-01 21:15:00', '2026-12-01 21:49:00'),
(4, 1, 1, 'ул. Фрунзе, 5', 'пл. Калинина, 1', 5.00, 14, 239.00, 'cancelled', '2026-12-03 12:40:00', NULL),
(1, 3, 2, 'ул. Ленина, 52', 'ул. Советская, 18', 3.50, 12, 299.50, 'in_progress', '2026-12-05 15:10:00', NULL),
(3, NULL, 1, 'пл. Карла Маркса, 5', 'ул. Титова, 22', 4.20, 11, 212.80, 'created', '2026-12-05 15:25:00', NULL);

-- 2.6. Оплаты
INSERT INTO payments (order_id, amount, payment_method, status, paid_at) VALUES
(1, 518.00, 'card', 'paid', '2026-10-05 08:42:00'),
(2, 371.80, 'sbp', 'paid', '2026-10-12 13:35:00'),
(3, 222.00, 'cash', 'paid', '2026-10-18 17:57:00'),
(4, 1086.00, 'card', 'paid', '2026-11-02 06:53:00'),
(5, 705.00, 'card', 'paid', '2026-11-07 19:11:00'),
(6, 254.60, 'sbp', 'paid', '2026-11-11 09:46:00'),
(7, 441.00, 'card', 'paid', '2026-11-15 15:30:00'),
(8, 205.00, 'card', 'refunded', '2026-11-19 11:06:00'),
(9, 299.00, 'cash', 'paid', '2026-11-22 14:19:00'),
(10, 1361.50, 'sbp', 'paid', '2026-11-25 11:05:00'),
(11, 491.80, 'card', 'paid', '2026-11-29 18:34:00'),
(12, 1643.00, 'card', 'paid', '2026-12-01 21:49:00'),
(13, 239.00, 'cash', 'refunded', NULL),
(14, 299.50, 'sbp', 'pending', NULL),
(15, 212.80, 'card', 'pending', NULL);

-- 2.7. Рейтинги
INSERT INTO ratings (order_id, client_id, driver_id, score, comment, created_at) VALUES
(1, 1, 1, 5, 'Быстрая подача в аэропорт, аккуратное вождение.', '2026-10-05 09:00:00'),
(2, 2, 3, 5, 'Чистый салон, вежливый водитель.', '2026-10-12 14:00:00'),
(3, 3, 1, 4, 'Хорошая поездка, но немного задержались в пробке.', '2026-10-18 18:15:00'),
(4, 4, 4, 5, 'Отличный комфорт и плавный ход!', '2026-11-02 07:10:00'),
(5, 1, 5, 5, NULL, '2026-11-07 19:30:00'),
(6, 5, 2, 3, 'В салоне было прохладно, водитель не сразу нашёл подъезд.', '2026-11-11 10:05:00'),
(9, 4, 1, 5, 'Всё супер, рекомендую.', '2026-11-22 14:40:00'),
(10, 1, 4, 4, NULL, '2026-11-25 11:20:00');