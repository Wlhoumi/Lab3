-- Лабораторная работа №3. Межтабличные связи. Вариант 31.
-- Выполнять блоки по одному в базе lab1_variant31 после лабораторной 1.

-- 1. Проверить обеспечение ссылочной целостности данных в базе данных.
SELECT conname AS constraint_name, conrelid::regclass AS dependent_table,
       confrelid::regclass AS referenced_table, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'track_occupancy'::regclass AND contype = 'f';

-- 2. Нарушить ссылочную целостность данных.
-- Трамвай 9999 не занимал пути; путь 9998 занимал незарегистрированный трамвай.
BEGIN;
INSERT INTO trams (tram_no, depot_no, model, build_year, overhaul_date,
                   total_seats, seated_seats, tram_length, bogie_count, section_count)
VALUES (9999, 1, 'Учебный трамвай', 2020, NULL, 100, 40, 25.00, 4, 2)
ON CONFLICT (tram_no) DO NOTHING;
ALTER TABLE track_occupancy DROP CONSTRAINT IF EXISTS occupancy_tram_fk;
INSERT INTO track_occupancy (depot_no, track_no, arrival_time, departure_time, tram_no, additional_info)
VALUES (9998, 9998, TIMESTAMP '2026-12-01 09:00:00', NULL, 9998, 'Учебный пример без трамвая')
ON CONFLICT (depot_no, track_no, arrival_time) DO NOTHING;
COMMIT;

-- 3. Выполнить запрос с левосторонним соединением.
-- Вывести информацию о трамваях и занимаемых ими путях в депо при условии, что:
-- если трамвай не занимал пути в депо, оставить пусто поле.
SELECT t.*, o.depot_no AS occupied_depot_no, o.track_no,
       o.arrival_time, o.departure_time, o.tram_no AS occupied_tram_no, o.additional_info
FROM trams t
LEFT JOIN track_occupancy o ON o.tram_no = t.tram_no
ORDER BY t.tram_no, o.arrival_time;

-- 4. Выполнить запрос с правосторонним соединением.
-- Вывести информацию о трамваях и занимаемых ими путях в депо при условии, что:
-- если путь занимал незарегистрированный трамвай, оставить пустое поле.
SELECT t.*, o.depot_no AS occupied_depot_no, o.track_no,
       o.arrival_time, o.departure_time, o.tram_no AS occupied_tram_no, o.additional_info
FROM trams t
RIGHT JOIN track_occupancy o ON o.tram_no = t.tram_no
ORDER BY o.tram_no, o.arrival_time;

-- 5. Выявить нарушение ссылочной целостности.
SELECT o.* FROM track_occupancy o
LEFT JOIN trams t ON t.tram_no = o.tram_no
WHERE t.tram_no IS NULL;

-- 6. Восстановить ссылочную целостность данных после скриншотов.
BEGIN;
DELETE FROM track_occupancy
WHERE depot_no = 9998 AND track_no = 9998
  AND arrival_time = TIMESTAMP '2026-12-01 09:00:00' AND tram_no = 9998;
DELETE FROM trams WHERE tram_no = 9999 AND model = 'Учебный трамвай';
ALTER TABLE track_occupancy ADD CONSTRAINT occupancy_tram_fk
FOREIGN KEY (tram_no) REFERENCES trams(tram_no)
ON UPDATE CASCADE ON DELETE CASCADE;
COMMIT;

-- Контроль: 0 записей без трамвая.
SELECT COUNT(*) AS orphan_occupancies
FROM track_occupancy o LEFT JOIN trams t ON t.tram_no = o.tram_no
WHERE t.tram_no IS NULL;
