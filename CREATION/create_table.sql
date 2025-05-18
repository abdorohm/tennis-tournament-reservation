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
DROP TABLE IF EXISTS GrandPublic CASCADE;
DROP TABLE IF EXISTS Handicap CASCADE;
DROP TABLE IF EXISTS LicenciesFFT CASCADE;
DROP TABLE IF EXISTS UtilisateursPremium CASCADE;
DROP TABLE IF EXISTS PresidentsClub CASCADE;
DROP TABLE IF EXISTS Utilisateurs CASCADE;
DROP TABLE IF EXISTS Connexions CASCADE;
DROP TABLE IF EXISTS Temps CASCADE;



-- Utilisateurs et leurs sous-tables

CREATE TABLE Utilisateurs (
    id BIGINT PRIMARY KEY,
    adresseMail VARCHAR(100) UNIQUE NOT NULL,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    dateNaiss DATE NOT NULL,
    CHECK (dateNaiss <= CURRENT_DATE)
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
    type_court VARCHAR(50) REFERENCES TypeCourt(nom),
    CHECK (capacite > 0)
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
    id_court BIGINT REFERENCES Court(id),
    date DATE NOT NULL,
    type_session VARCHAR(20) CHECK (type_session IN ('qualification', 'principal')),
    moment VARCHAR(20) CHECK (moment IN ('journée', 'soirée')),
    places INT NOT NULL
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
    nbMaxBillets INT,
    CHECK(date_debut < date_fin)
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
    prix DECIMAL(8,2),
    PRIMARY KEY(type_court, categorie)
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
    id_revente BIGINT PRIMARY KEY,
    id_revendeur INT REFERENCES Utilisateurs(id),
    id_acheteur INT REFERENCES Utilisateurs(id),
    id_billet INT REFERENCES Billet(id),
    date_revente TIMESTAMP,
    date_achat TIMESTAMP,
    prix DECIMAL(8,2),
    CHECK(id_acheteur <> id_revendeur),
    CHECK (date_revente < date_achat)
);


CREATE TABLE Temps (
    jour INTEGER NOT NULL,
    heure INTEGER NOT NULL CHECK (heure >= 0 AND heure < 24)
);


CREATE INDEX idx_file_att_id_user ON File_attente(id_utilisateur);

CREATE INDEX idx_date_connexion ON Connexions(date_connexion);

CREATE INDEX idx_match_tour ON Match(tour);

CREATE INDEX idx_matchs_id_joueur ON Match_Joueurs(id_joueur);

CREATE INDEX idx_revente_date_achat ON Revente(date_achat);

CREATE INDEX idx_revente_date_revente ON Revente(date_revente);

CREATE INDEX idx_court_categ_categ_nom ON Court_Categories(categorie_nom);

CREATE INDEX idx_session_date ON Session(date);

CREATE INDEX idx_billet_date ON Billet(date);