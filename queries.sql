-- ===================================================
-- Завдання 2: Нормалізація таблиці infectious_cases
-- ===================================================

-- Створення таблиці для унікальних сутностей (Entity + Code)
CREATE TABLE IF NOT EXISTS entities (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity_name VARCHAR(50) NOT NULL,
    code VARCHAR(50),
    UNIQUE KEY unique_entity_code (entity_name, code)
);

-- Заповнення таблиці entities унікальними значеннями
INSERT INTO entities (entity_name, code)
SELECT DISTINCT Entity, Code
FROM infectious_cases
WHERE Entity IS NOT NULL;

-- Створення нормалізованої таблиці з даними про захворювання
CREATE TABLE IF NOT EXISTS infectious_cases_normalized (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity_id INT NOT NULL,
    year INT,
    number_yaws VARCHAR(50),
    polio_cases INT,
    cases_guinea_worm INT,
    number_rabies DOUBLE,
    number_malaria DOUBLE,
    number_hiv DOUBLE,
    number_tuberculosis DOUBLE,
    number_smallpox VARCHAR(50),
    number_cholera_cases INT,
    UNIQUE KEY unique_entity_year (entity_id, year),
    FOREIGN KEY (entity_id) REFERENCES entities(id)
);

-- Заповнення нормалізованої таблиці даними
INSERT INTO infectious_cases_normalized (
    entity_id, year, number_yaws, polio_cases, cases_guinea_worm,
    number_rabies, number_malaria, number_hiv, number_tuberculosis,
    number_smallpox, number_cholera_cases
)
SELECT
    e.id,
    ic.Year,
    ic.Number_yaws,
    ic.polio_cases,
    ic.cases_guinea_worm,
    ic.Number_rabies,
    ic.Number_malaria,
    ic.Number_hiv,
    ic.Number_tuberculosis,
    ic.Number_smallpox,
    ic.Number_cholera_cases
FROM infectious_cases ic
JOIN entities e ON ic.Entity = e.entity_name
    AND (ic.Code = e.code OR (ic.Code IS NULL AND e.code IS NULL));


-- ===================================================
-- Завдання 3: Аналіз даних по Number_rabies
-- ===================================================

-- Статистика по Number_rabies для кожної комбінації Entity та Code
SELECT
    e.entity_name AS Entity,
    e.code AS Code,
    AVG(icn.number_rabies) AS avg_rabies,
    MIN(icn.number_rabies) AS min_rabies,
    MAX(icn.number_rabies) AS max_rabies,
    SUM(icn.number_rabies) AS sum_rabies
FROM infectious_cases_normalized icn
JOIN entities e ON icn.entity_id = e.id
WHERE icn.number_rabies IS NOT NULL
    AND icn.number_rabies != ''
GROUP BY e.id, e.entity_name, e.code
ORDER BY avg_rabies DESC
LIMIT 10;


-- ===================================================
-- Завдання 4: Колонка різниці в роках
-- ===================================================

-- Запит з обчисленням різниці років від початку року до поточної дати
SELECT
    year,
    MAKEDATE(year, 1) AS january_first,
    CURDATE() AS cur_date,
    ROUND(DATEDIFF(CURDATE(), MAKEDATE(year, 1)) / 365.25, 2) AS year_difference
FROM infectious_cases_normalized
WHERE year IS NOT NULL
GROUP BY year
ORDER BY year;


-- ===================================================
-- Завдання 5: Створення функції для обчислення різниці років
-- ===================================================

DELIMITER $$

CREATE FUNCTION IF NOT EXISTS calculate_year_difference(input_year INT)
RETURNS DOUBLE
DETERMINISTIC
NO SQL
BEGIN
    RETURN DATEDIFF(CURDATE(), MAKEDATE(input_year, 1)) / 365.25;
END$$

DELIMITER ;

-- Приклад 1: використання функції з даними з таблиці
SELECT
    year,
    MAKEDATE(year, 1) AS january_first,
    CURDATE() AS cur_date,
    ROUND(calculate_year_difference(year), 2) AS year_difference
FROM infectious_cases_normalized
WHERE year IS NOT NULL
GROUP BY year
ORDER BY year
LIMIT 10;

-- Приклад 2: використання функції з конкретним значенням
SELECT
    ROUND(calculate_year_difference(1996), 2) AS difference_from_1996,
    ROUND(calculate_year_difference(2000), 2) AS difference_from_2000,
    ROUND(calculate_year_difference(2020), 2) AS difference_from_2020;


-- ===================================================
-- Завдання 5 (альтернативна функція): Розрахунок захворювань за період
-- ===================================================

DELIMITER $$

CREATE FUNCTION IF NOT EXISTS calculate_cases_per_period(
    cases_per_year DOUBLE,
    period_divisor INT
)
RETURNS DOUBLE
DETERMINISTIC
NO SQL
BEGIN
    IF cases_per_year IS NULL OR cases_per_year = '' THEN
        RETURN NULL;
    END IF;

    RETURN cases_per_year / period_divisor;
END$$

DELIMITER ;

-- Приклад 1: використання функції з конкретними значеннями
SELECT
    'Приклад: 120 захворювань на рік' AS scenario,
    calculate_cases_per_period(120, 12) AS per_month,
    calculate_cases_per_period(120, 4) AS per_quarter,
    calculate_cases_per_period(120, 2) AS per_half_year;

-- Приклад 2: використання функції з реальними даними по сказу в Україні
SELECT
    e.entity_name AS Entity,
    icn.year AS Year,
    icn.number_rabies AS cases_per_year,
    ROUND(calculate_cases_per_period(icn.number_rabies, 12), 2) AS cases_per_month,
    ROUND(calculate_cases_per_period(icn.number_rabies, 4), 2) AS cases_per_quarter,
    ROUND(calculate_cases_per_period(icn.number_rabies, 2), 2) AS cases_per_half_year
FROM infectious_cases_normalized icn
JOIN entities e ON icn.entity_id = e.id
WHERE icn.number_rabies IS NOT NULL
    AND e.entity_name = 'Ukraine'
ORDER BY icn.year DESC
LIMIT 10;

-- Приклад 3: використання функції з даними по малярії для топ-5 регіонів
SELECT
    e.entity_name AS Entity,
    icn.year AS Year,
    ROUND(icn.number_malaria, 0) AS malaria_per_year,
    ROUND(calculate_cases_per_period(icn.number_malaria, 12), 2) AS per_month,
    ROUND(calculate_cases_per_period(icn.number_malaria, 4), 2) AS per_quarter,
    ROUND(calculate_cases_per_period(icn.number_malaria, 2), 2) AS per_half_year
FROM infectious_cases_normalized icn
JOIN entities e ON icn.entity_id = e.id
WHERE icn.number_malaria IS NOT NULL
    AND icn.year = 2015
ORDER BY icn.number_malaria DESC
LIMIT 5;
