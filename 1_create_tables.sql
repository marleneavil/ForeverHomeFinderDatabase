USE ForeverHomeFinder;

CREATE TABLE ANIMALS (
animal_id INT PRIMARY KEY AUTO_INCREMENT,
name VARCHAR(60) NOT NULL,
breed VARCHAR(80) NOT NULL,
date_of_birth DATE,
sex CHAR(1) Not NULL,
intake_date DATE NOT NULL,
status VARCHAR(20) NOT NULL,
species_id INT NOT NULL,
shelter_id INT NOT NULL,

);