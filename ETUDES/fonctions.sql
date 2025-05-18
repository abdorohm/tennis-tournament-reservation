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
    t_est_grand_public BOOLEAN;
    t_places_disponibles INT;
    t_position_file INT;
    t_connexion_id INT;
    t_file_id BIGINT;
BEGIN
    SELECT EXISTS(SELECT 1 FROM GrandPublic WHERE id = p_utilisateur_id) INTO t_est_grand_public;
    
    RAISE NOTICE 'Tentative de connexion pour utilisateur % ... ', p_utilisateur_id;
    IF NOT t_est_grand_public THEN
        RETURN 'Erreur : Seuls les utilisateurs GrandPublic peuvent se connecter';
    END IF;
    
    -- On regarde si l'utilisateur est déjà connecté
    IF EXISTS(SELECT 1 FROM Connexions WHERE id_utilisateur = p_utilisateur_id) THEN
        RETURN 'Utilisateur déjà connecté';
    END IF;
    
    -- On compte le nombre de connexions
    SELECT COUNT(*) INTO t_places_disponibles FROM Connexions;
    
    IF t_places_disponibles < 5 THEN -- limite = 5
        -- On trouve l'id pour l'utilisateur à connecter
        SELECT COALESCE(MAX(id), 0) + 1 INTO t_connexion_id FROM Connexions;
        
        INSERT INTO Connexions (id, id_utilisateur, date_connexion)
        VALUES (t_connexion_id, p_utilisateur_id, NOW());
        
        RETURN format('Connexion réussie pour utilisateur %s', p_utilisateur_id);
    ELSE
        -- On calcule l'id pour l'utilisateur à intégrer dans la file d'attente
        SELECT COALESCE(MAX(position), 0) + 1 INTO t_position_file FROM File_attente;
        SELECT COALESCE(MAX(file_id), 0) + 1 INTO t_file_id FROM File_attente;
        
        INSERT INTO File_attente (file_id, id_utilisateur, position, dateArrivee)
        VALUES (t_file_id, p_utilisateur_id, t_position_file, NOW());
        
        RETURN format('Serveur occupé - Vous êtes en position %s dans la file d''attente', t_position_file);
    END IF;
END;
$$ LANGUAGE plpgsql;


-- Prepare pour accéder aux événements disponibles
PREPARE accessible_events(BIGINT) AS
SELECT s.id, s.date, s.type_session, s.moment, c.nom AS court
FROM Session s
JOIN Court c ON s.id_court = c.id
WHERE NOT EXISTS (
    SELECT 1 FROM Achat a
    JOIN Billet b ON a.id_billet = b.id
    WHERE b.id_session = s.id AND a.id_utilisateur = $1
)
AND s.date >= CURRENT_DATE;

-- Procédure pour annuler une réservation
CREATE OR REPLACE FUNCTION annuler_reservation(p_utilisateur INT, p_billet INT)
RETURNS TEXT AS $$
BEGIN
    -- On vérifie si l'utilisateur existe
    IF NOT EXISTS (SELECT 1 FROM Utilisateurs WHERE id = p_utilisateur) THEN 
        RETURN format('Utilisateur %s n''existe pas.', p_utilisateur);
    END IF;

    -- On vérifie si le billet existe
    IF NOT EXISTS (SELECT 1 FROM Billet WHERE id = p_billet) THEN 
        RETURN format('Le billet %s n''existe pas.', p_billet);
    END IF;


    -- On vérifie si l'achat a bien été effectué
    IF NOT EXISTS (
        SELECT 1 FROM Achat a WHERE a.id_utilisateur = p_utilisateur AND a.id_billet = p_billet
    ) THEN
        RETURN 'Réservation non trouvée.';
    END IF;

    DELETE FROM Achat WHERE id_utilisateur = p_utilisateur AND id_billet = p_billet;

    RETURN 'Réservation annulée.';
END;
$$ LANGUAGE plpgsql;


-- retire un utilisateur de la file d'attente
CREATE OR REPLACE FUNCTION liberer_utilisateur_file(p_utilisateur_id INT)
RETURNS TEXT AS $$
BEGIN
    DELETE FROM File_attente WHERE id_utilisateur = p_utilisateur_id;
    RETURN 'Utilisateur retiré de la file d''attente. Il peut maintenant acheter.';
END;
$$ LANGUAGE plpgsql;


-- afficher les billets acheter par un utillisateur sur le site officiel
CREATE OR REPLACE FUNCTION voir_billets(p_utilisateur_id INT)
RETURNS TABLE (
    billet_id INT,
    date_achat TIMESTAMP,
    prix DECIMAL,
    session_id INT,
    date_session DATE
) AS $$
BEGIN
    RETURN QUERY
    SELECT a.id_billet, a.date, a.prix, s.id, s.date
    FROM Achat a
    JOIN Billet b ON a.id_billet = b.id
    JOIN Session s ON b.id_session = s.id
    WHERE a.id_utilisateur = p_utilisateur_id;
END;
$$ LANGUAGE plpgsql;


-- pour voir le propriétaire d'un billet
CREATE OR REPLACE FUNCTION proprietaire_billet(p_billet_id INT)
RETURNS INT AS $$
DECLARE
    t_existe BOOLEAN;
    t_dernier_acheteur INT;
    t_acheteur_initial INT;
BEGIN
    -- verifie si le billet existe
    SELECT EXISTS(SELECT 1 FROM Billet WHERE id = p_billet_id) INTO t_existe;

    IF NOT t_existe THEN
        RAISE EXCEPTION 'Le billet % n''existe pas.', p_billet_id;
    END IF;

    -- on recherche le derniere acheteur du billet dans la table revente
    SELECT r.id_acheteur INTO t_dernier_acheteur
    FROM Revente r
    JOIN Utilisateurs u ON u.id = r.id_acheteur
    WHERE r.id_billet = p_billet_id
    ORDER BY r.date_revente DESC
    LIMIT 1;

    IF t_dernier_acheteur IS NOT NULL THEN
        RETURN t_dernier_acheteur;
    END IF;

    -- sinon on cherche l'acheteur initial du billet dans la table achat
    SELECT a.id_utilisateur INTO t_acheteur_initial
    FROM Achat a
    JOIN Utilisateurs u ON u.id = a.id_utilisateur
    WHERE a.id_billet = p_billet_id
    LIMIT 1;

    IF t_acheteur_initial IS NOT NULL THEN
        RETURN t_acheteur_initial;
    END IF;

    -- sinon aucun proprietaire valide du billet est trouvé
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION purger_connexions_et_file()
RETURNS void AS $$
BEGIN
    DELETE FROM Connexions;

    DELETE FROM File_attente;

    RAISE NOTICE 'Toutes les connexions et la file d''attente ont été purgées.';
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION avancer_temps(nb_heures INT) 
RETURNS TEXT AS $$
DECLARE
    current_jour INT;
    current_heure INT;
    new_heure INT;
    new_jour INT;
BEGIN
    -- Récupérer le temps actuel
    SELECT jour, heure INTO current_jour, current_heure FROM Temps LIMIT 1;
    
    IF NOT FOUND THEN
        INSERT INTO Temps VALUES (0, 0);
        RETURN 'Temps initialisé à jour 0, heure 0';
    ELSE
        -- Calculer le nouveau temps
        new_heure := current_heure + nb_heures;
        new_jour := current_jour + (new_heure / 24);
        new_heure := new_heure % 24;
        
        -- Mettre à jour la table Temps
        UPDATE Temps SET 
            jour = new_jour,
            heure = new_heure;
        
        RETURN format('Temps avancé de %s heures. Nouveau temps: jour %s, heure %s', 
                     nb_heures, new_jour, new_heure);
    END IF;
END;
$$ LANGUAGE plpgsql;