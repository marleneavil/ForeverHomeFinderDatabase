-- 3_queries.sql
-- Forever Home Finder (CS 3743 Database Systems)
-- Caden Philip Tate, Sanjana, Marlene
--
-- Ten queries, each one answering something a shelter worker or an adopter
-- might really ask. Between them they use aggregates, joins, CONCAT,
-- DISTINCT, subqueries and ORDER BY. Run 0, 1 and 2 first. Nothing in here
-- changes any data.

USE ForeverHomeFinder;


-- 1. Which shelters are placing the most animals?
-- Joins shelter, animals and adoption, then counts the adoptions and adds
-- up the fees for each shelter.
SELECT s.shelter_name,
       COUNT(ad.adoption_id)      AS total_adoptions,
       SUM(ad.fee)                AS total_fees,
       ROUND(AVG(ad.fee), 2)      AS average_fee
FROM shelter s
JOIN animals a    ON a.shelter_id = s.shelter_id
JOIN adoption ad ON ad.animal_id = a.animal_id
GROUP BY s.shelter_id, s.shelter_name
ORDER BY total_adoptions DESC;


-- 2. The 15 most recent adoptions, written out as a sentence.
-- CONCAT builds the sentence from the adopter's name and the animal's name
-- and breed. Joins four tables. A lot of these land on 2026-09-16 (the latest
-- adoption date in our data), which is why fee is the second sort.
SELECT CONCAT(ap.first_name, ' ', ap.last_name, ' adopted ', a.name,
              ' (', a.breed, ')')   AS adoption_summary,
       s.shelter_name,
       ad.adoption_date,
       ad.fee
FROM adoption ad
JOIN adopter ap ON ap.adopter_id = ad.adopter_id
JOIN animals a   ON a.animal_id   = ad.animal_id
JOIN shelter s  ON s.shelter_id  = a.shelter_id
ORDER BY ad.adoption_date DESC, ad.fee DESC
LIMIT 15;


-- 3. Where can I find an available terrier-type dog?
-- This is the "what breeds are where" idea from the start of the project.
-- Change 'Dog' or the LIKE text to search for something else.
SELECT s.shelter_name,
       a.breed,
       COUNT(*) AS available_now
FROM animals a
JOIN species sp ON sp.species_id = a.species_id
JOIN shelter s ON s.shelter_id  = a.shelter_id
WHERE a.animal_status = 'available'
  AND sp.name = 'Dog'
  AND a.breed LIKE '%Terrier%'
GROUP BY s.shelter_name, a.breed
ORDER BY available_now DESC, s.shelter_name;


-- 4. Which cities do our adopters come from?
-- DISTINCT so each city only shows up once. Useful for picking where to
-- hold adoption events.
SELECT DISTINCT ap.city
FROM adopter ap
JOIN adoption ad ON ad.adopter_id = ap.adopter_id
ORDER BY ap.city;


-- 5. Which days were busier than the average day?
-- The average comes from a subquery inside the WHERE. This uses the real ACS
-- numbers, so it's about when the shelters actually get slammed.
SELECT intake_date,
       animals_received,
       performance_target,
       animals_received - performance_target AS over_target_by
FROM daily_intake
WHERE animals_received > (SELECT AVG(animals_received) FROM daily_intake)
ORDER BY animals_received DESC
LIMIT 10;


-- 6. Which available animals have no vaccine on record?
-- Subquery with NOT IN. It works as a to-do list for the vet techs.
SELECT a.animal_id,
       a.name AS animal_name,
       sp.name AS species_name,
       a.breed,
       s.shelter_name,
       a.intake_date
FROM animals a
JOIN species sp ON sp.species_id = a.species_id
JOIN shelter s ON s.shelter_id  = a.shelter_id
WHERE a.animal_status = 'available'
  AND a.animal_id NOT IN (SELECT v.animal_id FROM vaccinations v)
ORDER BY s.shelter_name, a.intake_date;


-- 7. Intake numbers for each year.
-- Total, average, quietest day, busiest day and how many days went over the
-- target, all in one query. (actual_count > target_count comes out as 1 or 0,
-- so SUM counts the days that were over.) Real ACS data again.
SELECT YEAR(intake_date)                          AS intake_year,
       COUNT(*)                                   AS days_recorded,
       SUM(animals_received)                          AS total_animals_taken_in,
       ROUND(AVG(animals_received), 1)                AS average_per_day,
       MIN(animals_received)                          AS quietest_day,
       MAX(animals_received)                          AS busiest_day,
       SUM(animals_received > performance_target)           AS days_over_target
FROM daily_intake
GROUP BY YEAR(intake_date)
ORDER BY intake_year;


-- 8. Donations broken down by how they were paid.
-- Count, total, average, smallest and largest for each method.
SELECT payment_method,
       COUNT(*)              AS number_of_donations,
       SUM(donation_amount)           AS total_given,
       ROUND(AVG(donation_amount), 2) AS average_gift,
       MIN(donation_amount)           AS smallest_gift,
       MAX(donation_amount)           AS largest_gift
FROM donation
GROUP BY payment_method
ORDER BY total_given DESC;


-- 9. Vaccine history for the animal with the most shots on record.
-- This is the "track an animal's medical history" feature. The subquery finds
-- the animal; if two are tied it takes the lower id.
SELECT CONCAT(a.name, ' the ', a.breed)  AS animal,
       v.vaccine_name,
       v.date_administered,
       v.next_due_date
FROM animals a
JOIN vaccinations v ON v.animal_id = a.animal_id
WHERE a.animal_id = (SELECT animal_id
                     FROM vaccinations
                     GROUP BY animal_id
                     ORDER BY COUNT(*) DESC, animal_id
                     LIMIT 1)
ORDER BY v.date_administered, v.vaccine_name;


-- 10. Do our animal records match the real intake numbers?
-- For 2026-09-01 through 2026-09-14 we built our animal data to match the
-- real ACS count for each day, so the difference column should be 0 on
-- every row. Joins our animals to the real daily_intake table.
SELECT d.intake_date,
       d.animals_received              AS real_acs_count,
       COUNT(a.animal_id)          AS animals_in_our_data,
       d.animals_received - COUNT(a.animal_id) AS difference
FROM daily_intake d
JOIN animals a ON a.intake_date = d.intake_date
GROUP BY d.intake_date, d.animals_received
ORDER BY d.intake_date;
