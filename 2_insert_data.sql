INSERT INTO shelter(shelter_id, shelter_name, city, address, capacity)
VALUES
(1, 'Happy Paws Shelter', 'San Antonio', '123 main st', 100),
(2, 'Second Chance Rescue', 'Austin', '456 Oak Ave', 75),
(3, 'Forever Friends Shelter', 'San Antonio', '789 River Rd', 120);

INSERT INTO species (species_id, name)
VALUES
(1, 'Dog'),
(2, 'Cat'),
(3, 'Rabbit'),
(4, 'Bird'),
(5, 'Guinea Pig');

INSERT INTO adopter (adopter_id, first_name, last_name, phone, email, address)
VALUES
(1, 'Sarah', 'Johnson', '2105551234', 'sarah@email.com', '123 Oak St'),
(2, 'Michael', 'Garcia', '2105555678', 'michael@email.com', '456 Pine St'),
(3, 'Emily', 'Davis', '5125559876', 'emily@email.com', '789 Cedar Ave');

INSERT INTO animals
(name, breed, date_of_birth, sex, intake_date, animal_status, species_id, shelter_id)
VALUES
('Buddy', 'Labrador Retriever', '2022-04-12', 'M', '2026-01-10', 'available', 1, 1),
('Luna', 'Siamese', '2023-06-20', 'F', '2026-01-12', 'on hold', 2, 2),
('Max', 'German Shepherd', '2021-09-15', 'M', '2026-01-15', 'adopted', 1, 1);
