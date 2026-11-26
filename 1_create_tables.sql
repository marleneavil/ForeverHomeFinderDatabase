USE ForeverHomeFinder;

CREATE TABLE IF NOT EXISTS shelter(
shelter_id INT PRIMARY KEY AUTO_INCREMENT,
shelter_name VARCHAR(100) NOT NULL,
city VARCHAR(100) NOT NULL,
address VARCHAR(150) NOT NULL,
capacity INT NOT NULL,
CONSTRAINT chk_shelter_capacity CHECK (capacity > 0)

);

CREATE TABLE IF NOT EXISTS species (
species_id INT PRIMARY KEY AUTO_INCREMENT,
name VARCHAR(40) NOT NULL UNIQUE
);


CREATE TABLE IF NOT EXISTS animals(
animal_id INT PRIMARY KEY AUTO_INCREMENT,
name VARCHAR(60) NOT NULL,
breed VARCHAR(80) NOT NULL,
date_of_birth DATE,
sex CHAR(1) NOT NULL,
intake_date DATE NOT NULL,
animal_status VARCHAR(20) NOT NULL DEFAULT "available",
species_id INT NOT NULL,
shelter_id INT NOT NULL,
CONSTRAINT fk_species_id
	FOREIGN KEY (species_id) REFERENCES species (species_id),
CONSTRAINT fk_shelter_id
	FOREIGN KEY (shelter_id) REFERENCES shelter (shelter_id),
CONSTRAINT chk_animal_status
	CHECK (animal_status IN ("available", "adopted", "medical hold", "transferred")),
CONSTRAINT chk_animal_dates
	CHECK (date_of_birth <= intake_date)
);


CREATE TABLE IF NOT EXISTS employee(
emp_id INT PRIMARY KEY AUTO_INCREMENT,
emp_first_name  VARCHAR(100) NOT NULL,
emp_last_name VARCHAR(100) NOT NULL,
role VARCHAR(50) NOT NULL,
hire_date DATE NOT NULL,
shelter_id INT NOT NULL,
CONSTRAINT fk_employee_shelter
	FOREIGN KEY (shelter_id) REFERENCES shelter (shelter_id)
);


CREATE TABLE IF NOT EXISTS vaccinations (
vaccination_id INT PRIMARY KEY  AUTO_INCREMENT,
vaccine_name VARCHAR(80) NOT NULL,
date_administered DATE NOT NULL,
next_due_date DATE,
animal_id INT NOT NULL,
CONSTRAINT fk_animal_id
	FOREIGN KEY (animal_id) REFERENCES animals (animal_id)
	ON DELETE CASCADE,
CONSTRAINT chk_vaccination_dates
	CHECK (next_due_date IS NULL OR next_due_date > date_administered)
);

CREATE TABLE IF NOT EXISTS adopter (
adopter_id INT PRIMARY KEY  AUTO_INCREMENT,
first_name VARCHAR(100) NOT NULL,
last_name VARCHAR(100) NOT NULL,
phone VARCHAR(20) NOT NULL,
email VARCHAR(120) UNIQUE,
address VARCHAR(150) NOT NULL,
city VARCHAR(100) NOT NULL DEFAULT 'San Antonio',
zip_code CHAR(5) NOT NULL

);

CREATE TABLE IF NOT EXISTS adoption (
adoption_id INT PRIMARY KEY AUTO_INCREMENT,
adoption_date DATE NOT NULL,
fee DECIMAL(8,2) NOT NULL,
animal_id INT NOT NULL UNIQUE,
adopter_id INT NOT NULL,
CONSTRAINT chk_adoption_fee CHECK (fee >= 0),
CONSTRAINT fk_adoption_animal
    FOREIGN KEY (animal_id) REFERENCES animals (animal_id),
CONSTRAINT fk_adoption_adopter
    FOREIGN KEY (adopter_id) REFERENCES adopter (adopter_id)
);


CREATE TABLE IF NOT EXISTS daily_intake (
intake_date DATE PRIMARY KEY,
animals_received INT NOT NULL,
performance_target INT NOT NULL

);

CREATE TABLE IF NOT EXISTS donation (
donation_id INT PRIMARY KEY AUTO_INCREMENT,
donor_name VARCHAR(100) NOT NULL,
donation_amount DECIMAL(10,2) NOT NULL CHECK (donation_amount > 0),
donation_date DATE NOT NULL,
payment_method VARCHAR(30) NOT NULL
);


-- The next three tables are filled in by the triggers in 4_trigger_procedures.sql.
-- No foreign keys on purpose, so a log row stays even after the animal is gone.

CREATE TABLE IF NOT EXISTS adoption_audit (
audit_id INT PRIMARY KEY AUTO_INCREMENT,
adoption_id INT NOT NULL,
animal_id INT NOT NULL,
adopter_id INT NOT NULL,
logged_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS animal_change_log (
log_id INT PRIMARY KEY AUTO_INCREMENT,
animal_id INT NOT NULL,
old_status VARCHAR(20),
new_status VARCHAR(20),
old_shelter_id INT,
new_shelter_id INT,
changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS animal_archive (
archive_id INT PRIMARY KEY AUTO_INCREMENT,
animal_id INT NOT NULL,
name VARCHAR(60) NOT NULL,
species_id INT NOT NULL,
breed VARCHAR(80) NOT NULL,
date_of_birth DATE,
sex CHAR(1) NOT NULL,
intake_date DATE NOT NULL,
animal_status VARCHAR(20) NOT NULL,
shelter_id INT NOT NULL,
deleted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
