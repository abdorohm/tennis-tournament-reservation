-- Utilisateurs et leurs sous-tables

CREATE TABLE Utilisateurs (
    id SERIAL PRIMARY KEY,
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
    tirage_id SERIAL PRIMARY KEY,
    id_utilisateur INT UNIQUE REFERENCES GrandPublic(id),
    dateInscription DATE,
    statut VARCHAR(20),
    dateTirage DATE,
    CHECK (
        EXTRACT(YEAR FROM AGE(dateTirage, (SELECT dateNaiss FROM Utilisateurs WHERE Utilisateurs.id = Tirage_au_sort.id_utilisateur))) >= 15
    )
);

-- File d'attente
CREATE TABLE File_attente (
    file_id SERIAL PRIMARY KEY,
    id_utilisateur INT REFERENCES GrandPublic(id),
    position INT,
    dateArrivee TIMESTAMP
);

-- Courts, catégories et types
CREATE TABLE TypeCourt (
    nom VARCHAR(50) PRIMARY KEY
);

CREATE TABLE Court (
    id SERIAL PRIMARY KEY,
    Nom VARCHAR(100) UNIQUE NOT NULL,
    capacite INT NOT NULL,
    typeCourt VARCHAR(50) REFERENCES TypeCourt(nom)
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
CREATE TABLE Session (
    id SERIAL PRIMARY KEY,
    date DATE NOT NULL,
    type_session VARCHAR(20) CHECK (type_session IN ('qualification', 'principal')),
    moment VARCHAR(20) CHECK (moment IN ('journée', 'soirée')),
    places INT NOT NULL
);

CREATE TABLE Match (
    id SERIAL PRIMARY KEY,
    tour VARCHAR(50),
    nb_sets INT,
    id_session INT REFERENCES Session(id)
);

CREATE TABLE Joueurs (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100),
    prenom VARCHAR(100),
    sexe CHAR(1) CHECK (sexe IN ('M', 'F'))
);

CREATE TABLE Match_Joueurs (
    id_match INT REFERENCES Match(id),
    id_joueur INT REFERENCES Joueurs(id),
    PRIMARY KEY(id_match, id_joueur)
);

-- Billets et restrictions
CREATE TABLE Restriction (
    id SERIAL PRIMARY KEY,
    date_debut DATE,
    date_fin DATE,
    nbMaxBillets INT
);

CREATE TABLE Billet (
    id SERIAL PRIMARY KEY,
    categorie VARCHAR(50) REFERENCES Categories(nom),
    prix DECIMAL(8,2),
    date DATE,
    id_session INT REFERENCES Session(id),
    id_restriction INT REFERENCES Restriction(id)
);

-- Transactions
CREATE TABLE Achat (
    id_utilisateur INT REFERENCES Utilisateurs(id),
    id_billet INT REFERENCES Billet(id),
    date DATE,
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