DROP TABLE IF EXISTS Achat CASCADE;
DROP TABLE IF EXISTS Revente CASCADE;
DROP TABLE IF EXISTS Billet CASCADE;
DROP TABLE IF EXISTS Prix CASCADE;
DROP TABLE IF EXISTS Restriction CASCADE;
DROP TABLE IF EXISTS Match_Joueurs CASCADE;
DROP TABLE IF EXISTS Match CASCADE;
DROP TABLE IF EXISTS Joueurs CASCADE;
DROP TABLE IF EXISTS Session CASCADE;
DROP TABLE IF EXISTS Court_Categories CASCADE;
DROP TABLE IF EXISTS Court CASCADE;
DROP TABLE IF EXISTS TypeCourt CASCADE;
DROP TABLE IF EXISTS Categories CASCADE;
DROP TABLE IF EXISTS File_attente CASCADE;
DROP TABLE IF EXISTS Tirage_au_sort CASCADE;
DROP TABLE IF EXISTS GrandPublic CASCADE;
DROP TABLE IF EXISTS Handicap CASCADE;
DROP TABLE IF EXISTS LicenciesFFT CASCADE;
DROP TABLE IF EXISTS UtilisateursPremium CASCADE;
DROP TABLE IF EXISTS PresidentsClub CASCADE;
DROP TABLE IF EXISTS Utilisateurs CASCADE;
DROP TABLE IF EXISTS Court_Session CASCADE;
DROP TABLE IF EXISTS Connexions CASCADE;



-- Utilisateurs et leurs sous-tables

CREATE TABLE Utilisateurs (
    id BIGINT PRIMARY KEY,
    adresseMail VARCHAR(100) UNIQUE NOT NULL,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    dateNaiss DATE NOT NULL
);

CREATE TABLE PresidentsClub (
    id INT PRIMARY KEY REFERENCES Utilisateurs(id),
    club VARCHAR(100) NOT NULL
);

CREATE TABLE UtilisateursPremium (
    id INT PRIMARY KEY REFERENCES Utilisateurs(id),
    debutAbonnement DATE NOT NULL
);

CREATE TABLE LicenciesFFT (
    id INT PRIMARY KEY REFERENCES Utilisateurs(id),
    numLicence VARCHAR(50) NOT NULL
);

CREATE TABLE Handicap (
    id INT PRIMARY KEY REFERENCES Utilisateurs(id),
    numCarteInvalidite VARCHAR(50) NOT NULL
);

CREATE TABLE GrandPublic (
    id INT PRIMARY KEY REFERENCES Utilisateurs(id)
);

-- Tirage au sort
CREATE TABLE Tirage_au_sort (
    tirage_id BIGINT PRIMARY KEY,
    id_utilisateur INT UNIQUE REFERENCES GrandPublic(id),
    dateInscription DATE,
    statut VARCHAR(20),
    dateTirage DATE,
    CHECK (dateTirage > DATE '2025-01-27' AND dateTirage < DATE '2025-02-09')
);


-- File d'attente
CREATE TABLE File_attente (
    file_id BIGINT PRIMARY KEY,
    id_utilisateur INT REFERENCES GrandPublic(id),
    position INT,
    dateArrivee TIMESTAMP
);

CREATE TABLE Connexions (
    id INT PRIMARY KEY,
    id_utilisateur INT UNIQUE REFERENCES GrandPublic(id),
    date_connexion TIMESTAMP
);

-- Courts, catégories et types
CREATE TABLE TypeCourt (
    nom VARCHAR(50) PRIMARY KEY
);

CREATE TABLE Court (
    id BIGINT PRIMARY KEY,
    nom VARCHAR(100) UNIQUE NOT NULL,
    capacite INT NOT NULL,
    type_court VARCHAR(50) REFERENCES TypeCourt(nom)
);

CREATE TABLE Categories (
    nom VARCHAR(50) PRIMARY KEY
);

CREATE TABLE Court_Categories (
    id_court INT REFERENCES Court(id),
    categorie_nom VARCHAR(50) REFERENCES Categories(nom),
    nbPlaces INT,
    PRIMARY KEY(id_court, categorie_nom)
);

-- Sessions, matchs, joueurs

CREATE TABLE Joueurs (
    id BIGINT PRIMARY KEY,
    nom VARCHAR(100),
    prenom VARCHAR(100),
    sexe CHAR(1) CHECK (sexe IN ('H', 'F'))
);


CREATE TABLE Session (
    id BIGINT PRIMARY KEY,
    date DATE NOT NULL,
    type_session VARCHAR(20) CHECK (type_session IN ('qualification', 'principal')),
    moment VARCHAR(20) CHECK (moment IN ('journée', 'soirée')),
    places INT NOT NULL
);

CREATE TABLE Court_Session (
    id_court INT REFERENCES Court(id),
    id_session INT REFERENCES Session(id),
    PRIMARY KEY(id_court, id_session)
);

CREATE TABLE Match (
    id BIGINT PRIMARY KEY,
    tour VARCHAR(50),
    nb_sets INT,
    id_session INT REFERENCES Session(id)
);

CREATE TABLE Match_Joueurs (
    id_match INT REFERENCES Match(id),
    id_joueur INT REFERENCES Joueurs(id),
    PRIMARY KEY(id_match, id_joueur)
);

-- Billets et restrictions
CREATE TABLE Restriction (
    id BIGINT PRIMARY KEY,
    type_court VARCHAR(50) REFERENCES TypeCourt(nom),
    date_debut DATE,
    date_fin DATE,
    nbMaxBillets INT
);

CREATE TABLE Billet (
    id BIGINT PRIMARY KEY,
    categorie VARCHAR(50) REFERENCES Categories(nom),
    date DATE,
    id_session INT REFERENCES Session(id)
);

CREATE TABLE Prix (
    type_court VARCHAR(50) REFERENCES TypeCourt(nom),
    categorie VARCHAR(50) REFERENCES Categories(nom),
    prix DECIMAL(8,2)
);

-- Transactions
CREATE TABLE Achat (
    id_utilisateur INT REFERENCES Utilisateurs(id),
    id_billet INT REFERENCES Billet(id),
    date TIMESTAMP,
    prix DECIMAL(8,2),
    PRIMARY KEY(id_utilisateur, id_billet)
);


CREATE TABLE Revente (
    id_utilisateur INT REFERENCES Utilisateurs(id),
    id_billet INT REFERENCES Billet(id),
    date DATE,
    prix DECIMAL(8,2),
    PRIMARY KEY(id_utilisateur, id_billet)
);


\COPY Utilisateurs (id, adresseMail, nom, prenom, dateNaiss) FROM 'DONNEES/utilisateurs.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Session (id, date, type_session, moment, places) FROM 'DONNEES/session.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Categories (nom) FROM 'DONNEES/categories.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Billet (id, categorie, date, id_session) FROM 'DONNEES/billet.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY PresidentsClub (id, club) FROM 'DONNEES/presidents.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY TypeCourt (nom) FROM 'DONNEES/typecourt.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Court (id, nom, capacite, type_court) FROM 'DONNEES/court.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\COPY Court_Session (id_court, id_session) FROM 'DONNEES/court_session.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
