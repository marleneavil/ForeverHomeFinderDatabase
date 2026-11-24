USE ForeverHomeFinder;

CREATE TABLE IF NOT EXISTS animals(
animal_id INT PRIMARY KEY AUTO_INCREMENT,
name VARCHAR(60) NOT NULL,
breed VARCHAR(80) NOT NULL,
date_of_birth DATE,
sex CHAR(1) Not NULL,
intake_date DATE NOT NULL,
status VARCHAR(20) NOT NULL,
species_id INT NOT NULL,
shelter_id INT NOT NULL

);

CREATE TABLE IF NOT EXISTS shelter(
shelter_id INT,
name VARCHAR(100) NOT NULL,
city VARCHAR(100) NOT NULL,
address VARCHAR(150) NOT NULL,
capacity INT NOT NULL

);

CREATE TABLE IF NOT EXISTS employee(
employee_id INT,
name VARCHAR(100) NOT NULL,
role VARCHAR(50) NOT NULL,
hire_date INT NOT NULL,
shelter_id INT NOT NULL
);

CREATE TABLE IF NOT EXISTS species (
species_id INT,
name VARCHAR(40) NOT NULL
);



