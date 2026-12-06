1. Создание таблиц и зависимостей

DROP TABLE IF EXISTS ratings CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS cars CASCADE;
DROP TABLE IF EXISTS clients CASCADE;
DROP TABLE IF EXISTS drivers CASCADE;
DROP TABLE IF EXISTS tariffs CASCADE;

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

2. Заполнение таблиц тестовыми данными