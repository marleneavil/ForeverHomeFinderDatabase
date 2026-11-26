-- 4_trigger_procedures.sql
-- Forever Home Finder (CS 3743 Database Systems)
-- Caden Philip Tate, Sanjana, Marlene
--
-- Adds the function, the view, three triggers and the stored procedure,
-- then runs a demo of each. Run it after 0, 1, 2 and 3.
--
-- The triggers are created after the data is loaded on purpose. If they
-- existed first, loading 700+ adoptions would have dumped a pile of rows
-- into the log tables.
--
-- The demos that change data run inside a transaction and get rolled back
-- at the end, so the database is the same afterward as it was before.

USE ForeverHomeFinder;


-- fn_age_group (function)
-- Gives back an age group for an animal: Baby (under 1 year), Young (1 to
-- under 3), Adult (3 to under 7) or Senior (7 and up). Same groups as the age
-- filter on our website.
-- Inputs: p_dob is the birth date, p_as_of is the date to measure age on
-- (usually CURDATE()). The date is passed in instead of calling CURDATE()
-- inside, so the same inputs always give the same answer.
DROP FUNCTION IF EXISTS fn_age_group;

DELIMITER $$
CREATE FUNCTION fn_age_group(p_dob DATE, p_as_of DATE)
RETURNS VARCHAR(10)
DETERMINISTIC
BEGIN
    DECLARE v_months INT;
    SET v_months = TIMESTAMPDIFF(MONTH, p_dob, p_as_of);

    IF v_months < 12 THEN
        RETURN 'Baby';
    ELSEIF v_months < 36 THEN
        RETURN 'Young';
    ELSEIF v_months < 84 THEN
        RETURN 'Adult';
    ELSE
        RETURN 'Senior';
    END IF;
END$$
DELIMITER ;


-- v_available_animals (view)
-- What someone browsing for a pet would see. It only has animals with status
-- 'available', with the species and shelter names already joined in and an
-- age group from fn_age_group. Adopted, transferred and medical hold animals
-- are left out.
-- Columns: animal_id, animal_name, species_name, breed, sex, age_group,
-- shelter_name, shelter_address, intake_date
CREATE OR REPLACE VIEW v_available_animals AS
SELECT a.animal_id,
       a.name AS animal_name,
       sp.name AS species_name,
       a.breed,
       a.sex,
       fn_age_group(a.date_of_birth, CURDATE()) AS age_group,
       s.shelter_name,
       s.address                                AS shelter_address,
       a.intake_date
FROM animals a
JOIN species sp ON sp.species_id = a.species_id
JOIN shelter s ON s.shelter_id  = a.shelter_id
WHERE a.animal_status = 'available';


-- trg_adoption_after_insert (INSERT trigger)
-- Runs after a row is added to adoption. If the animal is on medical hold or
-- was transferred, or the adoption date is before the animal came in, it
-- stops the insert with an error. Otherwise it sets the animal's status to
-- 'adopted' and writes a row to adoption_audit, so staff don't have to update
-- the animal by hand.
-- (Adopting the same animal twice is already blocked by the UNIQUE on
-- adoption.animal_id.)
DROP TRIGGER IF EXISTS trg_adoption_after_insert;

DELIMITER $$
CREATE TRIGGER trg_adoption_after_insert
AFTER INSERT ON adoption
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_intake DATE;

    SELECT animal_status, intake_date INTO v_status, v_intake
    FROM animals
    WHERE animal_id = NEW.animal_id;

    IF v_status IN ('medical hold', 'transferred') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'This animal is on medical hold or was transferred, so it cannot be adopted.';
    END IF;

    IF NEW.adoption_date < v_intake THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The adoption date cannot be before the animal was taken in.';
    END IF;

    UPDATE animals
    SET animal_status = 'adopted'
    WHERE animal_id = NEW.animal_id;

    INSERT INTO adoption_audit (adoption_id, animal_id, adopter_id)
    VALUES (NEW.adoption_id, NEW.animal_id, NEW.adopter_id);
END$$
DELIMITER ;


-- trg_animals_after_update (UPDATE trigger)
-- Runs after an animal is updated. If the status or the shelter changed, it
-- saves the old and new values in animal_change_log. Changes to other columns
-- (like fixing a breed) aren't logged. This gives us a history of status
-- changes and moves between shelters.
DROP TRIGGER IF EXISTS trg_animals_after_update;

DELIMITER $$
CREATE TRIGGER trg_animals_after_update
AFTER UPDATE ON animals
FOR EACH ROW
BEGIN
    IF NOT (OLD.animal_status <=> NEW.animal_status) OR NOT (OLD.shelter_id <=> NEW.shelter_id) THEN
        INSERT INTO animal_change_log
            (animal_id, old_status, new_status, old_shelter_id, new_shelter_id)
        VALUES
            (OLD.animal_id, OLD.animal_status, NEW.animal_status, OLD.shelter_id, NEW.shelter_id);
    END IF;
END$$
DELIMITER ;


-- trg_animals_before_delete (DELETE trigger)
-- Runs before an animal is deleted. Adopted animals can't be deleted because
-- of their adoption record, so for those it raises an error. Anything else
-- gets copied into animal_archive first so the record isn't lost. The
-- animal's vaccination rows go away with it (ON DELETE CASCADE).
DROP TRIGGER IF EXISTS trg_animals_before_delete;

DELIMITER $$
CREATE TRIGGER trg_animals_before_delete
BEFORE DELETE ON animals
FOR EACH ROW
BEGIN
    IF OLD.animal_status = 'adopted' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Adopted animals cannot be deleted because they have an adoption record.';
    END IF;

    INSERT INTO animal_archive
        (animal_id, name, species_id, breed, date_of_birth, sex,
         intake_date, animal_status, shelter_id)
    VALUES
        (OLD.animal_id, OLD.name, OLD.species_id, OLD.breed, OLD.date_of_birth,
         OLD.sex, OLD.intake_date, OLD.animal_status, OLD.shelter_id);
END$$
DELIMITER ;


-- sp_adopt_animal (stored procedure)
-- Does a whole adoption in one call. It checks that the animal and the
-- adopter exist and that the animal is available (with a clear error if not),
-- then adds the adoption dated today. The INSERT trigger takes it from there
-- and marks the animal as adopted.
-- Inputs: p_animal_id is the animal, p_adopter_id is the person adopting,
-- p_fee is the adoption fee (0 or more).
-- Returns one row with a sentence saying what happened.
DROP PROCEDURE IF EXISTS sp_adopt_animal;

DELIMITER $$
CREATE PROCEDURE sp_adopt_animal(
    IN p_animal_id  INT,
    IN p_adopter_id INT,
    IN p_fee        DECIMAL(6, 2)
)
BEGIN
    DECLARE v_status  VARCHAR(20);
    DECLARE v_animal  VARCHAR(40);
    DECLARE v_adopter VARCHAR(90);

    SELECT animal_status, name INTO v_status, v_animal
    FROM animals
    WHERE animal_id = p_animal_id;

    SELECT CONCAT(first_name, ' ', last_name) INTO v_adopter
    FROM adopter
    WHERE adopter_id = p_adopter_id;

    IF v_animal IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There is no animal with that id.';
    END IF;

    IF v_adopter IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'There is no adopter with that id.';
    END IF;

    IF v_status <> 'available' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That animal is not available for adoption.';
    END IF;

    INSERT INTO adoption (animal_id, adopter_id, adoption_date, fee)
    VALUES (p_animal_id, p_adopter_id, CURDATE(), p_fee);

    SELECT CONCAT(v_adopter, ' adopted ', v_animal, ' on ', CURDATE(),
                  ' for $', p_fee) AS result;
END$$
DELIMITER ;


-- ======================== DEMOS ========================

-- Function: age group for the five youngest available animals, then a count
-- of available animals in each age group.
SELECT name AS animal_name, date_of_birth,
       fn_age_group(date_of_birth, CURDATE()) AS age_group
FROM animals
WHERE animal_status = 'available'
ORDER BY date_of_birth DESC
LIMIT 5;

SELECT fn_age_group(date_of_birth, CURDATE()) AS age_group,
       COUNT(*) AS available_animals
FROM animals
WHERE animal_status = 'available'
GROUP BY age_group
ORDER BY available_animals DESC;


-- View: young cats looking for a home. No joins needed here since the view
-- already has them.
SELECT animal_name, breed, sex, age_group, shelter_name
FROM v_available_animals
WHERE species_name = 'Cat'
  AND age_group IN ('Baby', 'Young')
ORDER BY shelter_name, animal_name
LIMIT 10;


-- Things that should get blocked.
-- A statement that fails would normally stop this whole script, so these run
-- inside a temporary procedure that catches each error and prints the
-- message. The procedure is dropped right after. You should see four results,
-- in this order:
--   1. deleting an adopted animal (DELETE trigger message)
--   2. adopting an animal on medical hold (INSERT trigger message)
--   3. adopting an animal that's already adopted (duplicate key error from
--      the UNIQUE on adoption.animal_id)
--   4. calling sp_adopt_animal on an adopted animal (the procedure's own
--      message)
DROP PROCEDURE IF EXISTS demo_blocked_actions;

DELIMITER $$
CREATE PROCEDURE demo_blocked_actions()
BEGIN
    DECLARE v_adopted_id INT;
    DECLARE v_hold_id    INT;
    DECLARE v_message    TEXT;

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
        SELECT v_message AS blocked_with_message;
    END;

    SELECT MIN(animal_id) INTO v_adopted_id FROM animals WHERE animal_status = 'adopted';
    SELECT MIN(animal_id) INTO v_hold_id    FROM animals WHERE animal_status = 'medical hold';

    DELETE FROM animals WHERE animal_id = v_adopted_id;

    INSERT INTO adoption (animal_id, adopter_id, adoption_date, fee)
    VALUES (v_hold_id, 1, CURDATE(), 80.00);

    INSERT INTO adoption (animal_id, adopter_id, adoption_date, fee)
    VALUES (v_adopted_id, 1, CURDATE(), 80.00);

    CALL sp_adopt_animal(v_adopted_id, 1, 80.00);
END$$
DELIMITER ;

CALL demo_blocked_actions();
DROP PROCEDURE demo_blocked_actions;


-- Demos that change data. Everything from here down to the ROLLBACK gets
-- undone.
START TRANSACTION;

-- Pick an animal and an adopter to use. An adopter with no adoptions is
-- someone who signed up but hasn't adopted yet.
SET @animal_1  = (SELECT MIN(animal_id) FROM animals WHERE animal_status = 'available');
SET @adopter_1 = (SELECT MIN(adopter_id) FROM adopter
                  WHERE adopter_id NOT IN (SELECT adopter_id FROM adoption));

-- INSERT trigger: the animal starts out 'available'.
SELECT animal_id, name, animal_status FROM animals WHERE animal_id = @animal_1;

-- Add the adoption. We never touch the animals table ourselves.
INSERT INTO adoption (animal_id, adopter_id, adoption_date, fee)
VALUES (@animal_1, @adopter_1, CURDATE(), 85.00);

-- Now the status says 'adopted' and there's a row in adoption_audit.
SELECT animal_id, name, animal_status FROM animals WHERE animal_id = @animal_1;
SELECT * FROM adoption_audit;

-- UPDATE trigger: the status change from the adoption above is already in
-- the log (the INSERT trigger's UPDATE fires this trigger). Next, put another
-- animal on medical hold and then move it to a different shelter. That's two
-- more log rows.
SET @animal_2 = (SELECT MIN(animal_id) FROM animals WHERE animal_status = 'available');

UPDATE animals SET animal_status = 'medical hold' WHERE animal_id = @animal_2;
UPDATE animals SET shelter_id = IF(shelter_id = 4, 3, 4) WHERE animal_id = @animal_2;

-- This one doesn't change the status or the shelter, so it should NOT show up
-- in the log.
UPDATE animals SET breed = breed WHERE animal_id = @animal_2;

SELECT * FROM animal_change_log ORDER BY log_id;

-- DELETE trigger: delete an animal that was transferred out. It should land
-- in animal_archive and its vaccination rows should disappear.
SET @animal_3 = (SELECT MIN(animal_id) FROM animals WHERE animal_status = 'transferred');

SELECT COUNT(*) AS vaccinations_before_delete
FROM vaccinations WHERE animal_id = @animal_3;

DELETE FROM animals WHERE animal_id = @animal_3;

SELECT * FROM animal_archive;
SELECT COUNT(*) AS vaccinations_after_delete
FROM vaccinations WHERE animal_id = @animal_3;

-- Stored procedure: one call does the whole adoption, for the next available
-- animal and the next adopter who hasn't adopted yet.
SET @animal_4  = (SELECT MIN(animal_id) FROM animals WHERE animal_status = 'available');
SET @adopter_2 = (SELECT MIN(adopter_id) FROM adopter
                  WHERE adopter_id NOT IN (SELECT adopter_id FROM adoption));

CALL sp_adopt_animal(@animal_4, @adopter_2, 95.00);

SELECT animal_id, name, animal_status FROM animals WHERE animal_id = @animal_4;

-- Undo all of it so the data goes back to how it was loaded.
ROLLBACK;
