\COPY Utilisateurs (id, adresseMail, nom, prenom, dateNaiss) FROM 'DONNEES/utilisateurs.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Categories (nom) FROM 'DONNEES/categories.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY PresidentsClub (id, club) FROM 'DONNEES/presidents.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY TypeCourt (nom) FROM 'DONNEES/typecourt.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Court (id, nom, capacite, type_court) FROM 'DONNEES/court.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Session (id, id_court, date, type_session, moment, places) FROM 'DONNEES/session.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Billet (id, categorie, date, id_session) FROM 'DONNEES/billet.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY GrandPublic (id) FROM 'DONNEES/grandpublic.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');