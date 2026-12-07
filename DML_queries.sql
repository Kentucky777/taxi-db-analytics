-- 1. Запросы к спроектированной базе

/*
Поиск поездок по ключевым объектам маршрута, диапазону стоимости и статусу
Назначение: выборка завершённых или выполняемых заказов стоимостью от 250 до 1500 руб., связанных с ул. Ленина или аэропортом Толмачёво, 
с сортировкой по убыванию цены и возрастанию времени создания.
*/
SELECT
    o.order_id,
    o.pickup_address,
    o.dropoff_address,
    o.distance_km,
    o.price,
    o.status,
    o.created_at
FROM orders o
WHERE o.status IN ('completed', 'in_progress')
  AND o.price BETWEEN 250.00 AND 1500.00
  AND (o.pickup_address ILIKE '%Ленина%' OR o.dropoff_address ILIKE '%Толмачёво%')
ORDER BY o.price DESC, o.created_at ASC;


/*
Детализированный журнал заказов с данными о клиентах, водителях, авто и оплате
Назначение: получение сводной карточки по всем заказам, включая новые заявки без назначенного водителя, с форматированием даты и заменой пустых значений.
*/
SELECT
    o.order_id,
    c.full_name AS client_name,
    COALESCE(c.email, 'Не указан') AS client_email,
    COALESCE(d.full_name, 'Водитель не назначен') AS driver_name,
    COALESCE(car.brand || ' ' || car.model || ' (' || car.color || ')', '—') AS car_info,
    t.name AS tariff_name,
    o.price,
    ROUND(o.price / o.distance_km, 2) AS avg_price_per_km,
    p.payment_method,
    p.status AS payment_status,
    TO_CHAR(o.created_at, 'DD.MM.YYYY HH24:MI') AS order_time
FROM orders o
INNER JOIN clients c ON o.client_id = c.client_id
INNER JOIN tariffs t ON o.tariff_id = t.tariff_id
LEFT JOIN drivers d ON o.driver_id = d.driver_id
LEFT JOIN cars car ON d.driver_id = car.driver_id
LEFT JOIN payments p ON o.order_id = p.order_id
ORDER BY o.order_id;


/*
Показатели эффективности водителей (выручка, средний чек и рейтинг)
Назначение: расчёт стажа, количества завершённых поездок, суммарной выручки, среднего и максимального чека, а также средней оценки для водителей, 
выполнивших не менее 2 заказов на сумму свыше 800 руб.
*/
SELECT
    d.driver_id,
    d.full_name AS driver_name,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, d.hire_date)) AS experience_years,
    COUNT(o.order_id) AS completed_orders,
    SUM(o.price) AS total_revenue,
    ROUND(AVG(o.price), 2) AS avg_check,
    MAX(o.price) AS max_order_price,
    ROUND(AVG(r.score), 2) AS avg_rating
FROM drivers d
INNER JOIN orders o ON d.driver_id = o.driver_id
LEFT JOIN ratings r ON o.order_id = r.order_id
WHERE o.status = 'completed'
GROUP BY d.driver_id, d.full_name, d.hire_date
HAVING COUNT(o.order_id) >= 2 AND SUM(o.price) > 800.00
ORDER BY total_revenue DESC;
/*
Клиенты с безналичной оплатой и средним чеком выше среднего по сервису
Назначение: выявление наиболее доходных клиентов, оплативших поездки банковской картой или через СБП, 
чей средний чек превышает общий средний чек завершённых поездок по всему оператору такси.
*/
SELECT
    c.client_id,
    c.full_name,
    COUNT(o.order_id) AS trips_count,
    ROUND(AVG(o.price), 2) AS client_avg_check,
    (SELECT ROUND(AVG(price), 2) FROM orders WHERE status = 'completed') AS service_avg_check
FROM clients c
INNER JOIN orders o ON c.client_id = o.client_id
WHERE o.status = 'completed'
  AND o.order_id IN (
      SELECT order_id
      FROM payments
      WHERE status = 'paid' AND payment_method IN ('card', 'sbp')
  )
GROUP BY c.client_id, c.full_name
HAVING AVG(o.price) > (
    SELECT AVG(price)
    FROM orders
    WHERE status = 'completed'
)
ORDER BY client_avg_check DESC;


/*
Поиск водителей, ещё не выполнивших ни одного заказа
Назначение: получение идентификатора и ФИО водителей, по которым в системе пока отсутствуют заказы (для приоритетного распределения новых заявок).
*/
SELECT
    d.driver_id,
    d.full_name
FROM drivers d
WHERE NOT EXISTS (
    SELECT 1
    FROM orders o
    WHERE o.driver_id = d.driver_id
);


/*
Ранжирование поездок и расчёт долей выручки в разрезе тарифов
Назначение: построение рейтинга завершённых поездок по стоимости внутри каждого тарифного класса с расчётом общей выручки тарифа и процентного вклада каждой поездки.
*/
WITH completed_trips AS (
    SELECT
        o.order_id,
        t.name AS tariff_name,
        d.full_name AS driver_name,
        o.pickup_address || ' -> ' || o.dropoff_address AS route,
        o.price
    FROM orders o
    INNER JOIN tariffs t ON o.tariff_id = t.tariff_id
    INNER JOIN drivers d ON o.driver_id = d.driver_id
    WHERE o.status = 'completed'
)
SELECT
    tariff_name,
    order_id,
    driver_name,
    route,
    price,
    ROW_NUMBER() OVER (PARTITION BY tariff_name ORDER BY price DESC) AS rank_in_tariff,
    SUM(price) OVER (PARTITION BY tariff_name) AS tariff_total_revenue,
    ROUND(price * 100.0 / SUM(price) OVER (PARTITION BY tariff_name), 2) AS share_in_tariff_pct
FROM completed_trips
ORDER BY tariff_total_revenue DESC, rank_in_tariff ASC;