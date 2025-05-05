-- Procédure pour ajouter un utilisateur
CREATE OR REPLACE FUNCTION inserer_utilisateur(
    t_id BIGINT,
    t_adresseMail VARCHAR(100),
    t_nom VARCHAR(50),
    t_prenom VARCHAR(50),
    t_dateNaiss DATE,
    t_categorie VARCHAR(30),
    arg_categorie TEXT DEFAULT NULL
) RETURNS TEXT AS $$
BEGIN 
    INSERT INTO Utilisateurs(id,adresseMail,nom,prenom,dateNaiss)
    VALUES (t_id, t_adresseMail, t_nom, t_prenom, t_dateNaiss);

    CASE t_categorie
        WHEN ('president_club') THEN INSERT INTO PresidentsClub(id,club) VALUES (t_id, arg_categorie);
        WHEN ('licencie_fft') THEN INSERT INTO LicenciesFFT(id,numLicence) VALUES (t_id, arg_categorie);
        WHEN ('utilisateur_premium') THEN INSERT INTO UtilisateursPremium(id, debutAbonnement) VALUES (t_id, arg_categorie::DATE);
        WHEN ('handicap') THEN INSERT INTO Handicap(id, numCarteInvalidite) VALUES (t_id, arg_categorie);
        WHEN ('grand_public') THEN INSERT INTO GrandPublic(id) VALUES (t_id); 
        ELSE RAISE EXCEPTION 'Catégorie utilisateur non reconnue : % ', t_categorie;
    END CASE;

    RETURN 'Utilisateur inséré avec succès';

END;
$$ LANGUAGE plpgsql;


-- Procédure pour insérer un match
CREATE OR REPLACE FUNCTION inserer_match (
    t_id BIGINT,
    t_tour VARCHAR(50),
    t_nb_sets INT,
    t_id_session INT,
    id_j1 INT,
    id_j2 INT
) RETURNS TEXT AS $$ 
DECLARE
    match_id BIGINT;
BEGIN 

    IF id_j1 = id_j2 THEN
        RAISE EXCEPTION 'Un joueur ne peut pas jouer contre lui-même';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM Joueurs WHERE id = id_j1) THEN
        RAISE EXCEPTION 'Joueur 1 (ID: %) non trouvé', id_j1;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM Joueurs WHERE id = id_j2) THEN
        RAISE EXCEPTION 'Joueur 2 (ID: %) non trouvé', id_j2;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Session WHERE id = t_id_session) THEN
        RAISE EXCEPTION 'Session (ID: %) non trouvée', t_id_session;
    END IF;

    INSERT INTO Match(tour, nb_sets, id_session)
    VALUES (t_tour, t_nb_sets, t_id_session)
    RETURNING id INTO match_id;
    
    INSERT INTO Match_Joueurs(id_match, id_joueur) VALUES (match_id, id_j1);
    INSERT INTO Match_Joueurs(id_match, id_joueur) VALUES (match_id, id_j2);

    RETURN 'Match créé avec succès';

END;
$$ LANGUAGE plpgsql;


-- Procédure pour insérer une session
CREATE OR REPLACE FUNCTION inserer_session(
    t_id BIGINT,
    t_date DATE,
    t_type_session VARCHAR(20),
    t_moment VARCHAR(20),
    t_places INT,
    t_id_court INT
) RETURNS TEXT AS $$
DECLARE 
    capa_court INT;
BEGIN 
    IF t_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Erreur: La date ne peut pas être dans le passé';
    END IF;

    IF t_places <= 0 THEN
        RAISE EXCEPTION 'Le nombre de places doit être positif';
    END IF;

    SELECT capacite INTO capa_court FROM Court WHERE id = t_id_court;

    IF capa_court IS NULL THEN 
        RAISE EXCEPTION 'Le court n existe pas % ', t_id_court;
    END IF;

    IF t_places > capa_court THEN 
        RAISE EXCEPTION 'Le nombre de places spécifié est plus grand que la capacité du court';
    END IF;


    INSERT INTO Session(id, date, type_session, moment, places) 
    VALUES (t_id, t_id_court, t_date, t_type_session, t_moment, t_places);

    RETURN 'Session créée avec succès';
END;
$$ LANGUAGE plpgsql;


-- Procédure pour acheter un billet à l'utilisateur
CREATE OR REPLACE FUNCTION achat(
    t_id_user BIGINT,
    t_id_billet INT,
    t_date DATE
) RETURNS TEXT AS $$
DECLARE
    t_categorie VARCHAR(50);
    t_prix DECIMAL(8,2);
    t_typecourt VARCHAR(50);
BEGIN   
    RAISE NOTICE 'Tentative d achat pour l utilisateur % pour le billet % ... ', t_id_user, t_id_billet;
    IF NOT EXISTS (SELECT 1 FROM Utilisateurs WHERE id = t_id_user) THEN
        RETURN format('Erreur : utilisateur inexistant %s.', t_id_user);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Billet WHERE id = t_id_billet) THEN
        RETURN 'Erreur : billet inexistant.';
    END IF;

    IF EXISTS (SELECT 1 FROM Achat WHERE id_billet = t_id_billet) THEN 
        RETURN format('Le billet %s a déjà été acheté.', t_id_billet); 
    END IF;


    -- On récupère la catégorie du billet
    SELECT categorie INTO t_categorie FROM billet WHERE id = t_id_billet;

    -- On récupère le type de court du billet
    SELECT type_court INTO t_typecourt FROM billet b 
    JOIN Session s on b.id_session = s.id
    JOIN Court c on s.id_court = c.id;


    -- Avec catégorie,type_court on récupère le prix
    SELECT prix INTO t_prix FROM Prix WHERE type_court = t_typecourt AND categorie = t_categorie;

    INSERT INTO Achat(id_utilisateur, id_billet, date, prix)
    VALUES (t_id_user, t_id_billet, t_date, t_prix);

    RETURN 'Achat réussi';


END;
$$ LANGUAGE plpgsql;


-- Procédure pour connecter un utilisateur
CREATE OR REPLACE FUNCTION connecter(p_utilisateur_id INT)
RETURNS TEXT AS $$
DECLARE
    est_grand_public BOOLEAN;
    places_disponibles INT;
    position_file INT;
    connexion_id INT;
BEGIN
    SELECT EXISTS(SELECT 1 FROM GrandPublic WHERE id = p_utilisateur_id) INTO est_grand_public;
    
    IF NOT est_grand_public THEN
        RETURN 'Erreur : Seuls les utilisateurs GrandPublic peuvent se connecter';
    END IF;
    
    -- On regarde si l'utilisateur est déjà connecté
    IF EXISTS(SELECT 1 FROM Connexions WHERE id_utilisateur = p_utilisateur_id) THEN
        RETURN 'Utilisateur déjà connecté';
    END IF;
    
    -- On compte le nombre de connexions
    SELECT COUNT(*) INTO places_disponibles FROM Connexions;
    
    IF places_disponibles < 5 THEN -- limite = 5
        -- On trouve l'id pour l'utilisateur à connecter
        SELECT COALESCE(MAX(id), 0) + 1 INTO connexion_id FROM Connexions;
        
        INSERT INTO Connexions (id, id_utilisateur, date_connexion)
        VALUES (connexion_id, p_utilisateur_id, NOW());
        
        RETURN 'Connexion réussie';
    ELSE
        -- On calcule l'id pour l'utilisateur à intégrer dans la file d'attente
        SELECT COALESCE(MAX(position), 0) + 1 INTO position_file FROM File_attente;
        
        INSERT INTO File_attente (file_id, id_utilisateur, position, dateArrivee)
        VALUES (nextval('file_attente_file_id_seq'), p_utilisateur_id, position_file, NOW());
        
        RETURN 'Serveur occupé - Vous êtes en position ' || position_file || ' dans la file d''attente';
    END IF;
END;
$$ LANGUAGE plpgsql;
