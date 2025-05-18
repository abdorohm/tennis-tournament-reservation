DROP TRIGGER IF EXISTS trigger_verifier_date_achat ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_nb_billets ON Achat;
DROP TRIGGER IF EXISTS trigger_billet_unique ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_date_billet ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_prix_billet ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_date_revente ON Revente;
DROP TRIGGER IF EXISTS trigger_verifier_prix_revente ON Revente;
DROP TRIGGER IF EXISTS trigger_verifier_billet_deja_achete ON Achat;
DROP TRIGGER IF EXISTS controle_temps_trigger ON Temps;



CREATE OR REPLACE FUNCTION verifier_reservation_date()
RETURNS TRIGGER AS $$
DECLARE
    date_debut DATE;
    date_fin DATE;
    date_achat DATE;
BEGIN
    -- On regarde ici si les dates d'achat coïncident avec la catégorie de l'utilisateur
    date_achat := NEW.date;
    IF EXISTS(SELECT 1 FROM PresidentsClub WHERE PresidentsClub.id = NEW.id_utilisateur) THEN 
        RAISE NOTICE 'L utilisateur est un président de club...';
        date_debut := MAKE_DATE(2025,1,27);
        date_fin := MAKE_DATE(2025,2,9);
    ELSIF EXISTS(SELECT 1 FROM LicenciesFFT WHERE LicenciesFFT.id = NEW.id_utilisateur) THEN 
        date_debut := MAKE_DATE(2025,2,20);
        date_fin := MAKE_DATE(2025,2,24);
    ELSIF EXISTS(SELECT 1 FROM UtilisateursPremium WHERE UtilisateursPremium.id = NEW.id_utilisateur) THEN 
        date_debut := MAKE_DATE(2025,3,12);
        date_fin := MAKE_DATE(2025,3,16);
    ELSIF EXISTS(SELECT 1 FROM Handicap WHERE Handicap.id = NEW.id_utilisateur) THEN 
        date_debut := MAKE_DATE(2025,3,12);
        date_fin := MAKE_DATE(2025,5,31);
    ELSE 
        -- Le cas grand public est déjà géré dans le trigger dédié
        RETURN NEW;
    END IF;

    IF date_achat < date_debut OR date_achat > date_fin THEN 
        RAISE EXCEPTION 'Les dates d achat sont déjà passées';
    END IF;

    RETURN NEW;

END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trigger_verifier_date_achat
BEFORE INSERT OR UPDATE ON Achat
FOR EACH ROW
EXECUTE FUNCTION verifier_reservation_date();


CREATE OR REPLACE FUNCTION verifier_nb_billets()
RETURNS TRIGGER AS $$
DECLARE
    t_type_court VARCHAR(20);
    t_date_billet DATE;
    t_nb_billets_existants INT;
    t_limite_billets INT := NULL;
BEGIN
    -- On récupère la date et le type de court du billet
    SELECT b.date, c.type_court INTO t_date_billet, t_type_court
    FROM Billet b
    JOIN Session s ON b.id_session = s.id
    JOIN Court c ON s.id_court = c.id
    WHERE b.id = NEW.id_billet
    LIMIT 1;

    -- On détermine ensuite la limite en fonction des restrictions 
    IF t_type_court = 'Principal' THEN
        RAISE NOTICE 'Court Principal, date % ...', t_date_billet;
        t_limite_billets := 4; -- 4 billets max pour courts principaux (toujours)
    
    ELSIF t_type_court = 'Annexe' THEN
        RAISE NOTICE 'Court annexe, date % ...', t_date_billet;
        IF t_date_billet BETWEEN DATE '2025-05-25' AND DATE '2025-06-01' THEN
            t_limite_billets := 4; -- 4 billets max pour annexes du 25 mai au 1er juin
        ELSIF t_date_billet BETWEEN DATE '2025-06-02' AND DATE '2025-06-08' THEN
            t_limite_billets := 15; -- 15 billets max pour annexes du 2 au 8 juin
        END IF;
    END IF;

    -- Si aucune limite définie pour cette combinaison date/type, on autorise
    IF t_limite_billets IS NULL THEN
        RETURN NEW;
    END IF;

    -- On compte les billets existants pour cet utilisateur selon les critères
    SELECT COUNT(*) INTO t_nb_billets_existants
    FROM Achat a
    JOIN Billet b ON a.id_billet = b.id
    JOIN Session s ON b.id_session = s.id
    JOIN Court c ON s.id_court = c.id
    WHERE a.id_utilisateur = NEW.id_utilisateur
      AND c.type_court = t_type_court
      AND (
          -- Pour les courts principaux: pas de restriction de date
          (t_type_court = 'Principal')
          OR
          -- Pour les courts annexes: vérifier les plages de dates
          (t_type_court = 'Annexe' AND 
           ((t_date_billet BETWEEN DATE '2025-05-25' AND DATE '2025-06-01')
            OR
            (t_date_billet BETWEEN DATE '2025-06-02' AND DATE '2025-06-08')))
      );

    -- Et on vérifie si la limite est atteinte
    IF t_nb_billets_existants >= t_limite_billets THEN
        RAISE EXCEPTION 
            'Limite de % billets atteinte pour les courts % (date: %)',
            t_limite_billets, t_type_court, t_date_billet;
    END IF;

    RAISE NOTICE 'Billets existants % , Billets limites % ', t_nb_billets_existants, t_limite_billets;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_nb_billets 
BEFORE INSERT ON Achat
FOR EACH ROW 
EXECUTE FUNCTION verifier_nb_billets();


-- empeche un utilisateur d'acheter 2 fois le même billet
CREATE OR REPLACE FUNCTION verifier_billet_unique()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM Achat
        WHERE id_utilisateur = NEW.id_utilisateur
          AND id_billet = NEW.id_billet
    ) THEN
        RAISE EXCEPTION 'Cet utilisateur a déjà acheté ce billet.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_billet_unique
BEFORE INSERT ON Achat
FOR EACH ROW
EXECUTE FUNCTION verifier_billet_unique();


-- vérifie que la date d'achat du billet concerne une session qui n'est pas encore passée
CREATE OR REPLACE FUNCTION verifier_date_billet()
RETURNS TRIGGER AS $$
DECLARE 
    t_date_session DATE;
BEGIN 
    SELECT s.date into t_date_session
    FROM Billet b 
    JOIN Session s ON b.id_session = s.id 
    WHERE b.id = NEW.id_billet;

    IF t_date_session < CURRENT_DATE THEN 
        RAISE EXCEPTION 'Impossible d''acheter un billet pour une session déjà passée (%).', date_session;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_date_billet 
BEFORE INSERT ON Achat 
FOR EACH ROW 
EXECUTE FUNCTION verifier_date_billet();


-- verifie si le prix d'achat est correct par rapport à la table prix 
CREATE OR REPLACE FUNCTION verifier_prix_billet()
RETURNS TRIGGER AS $$
DECLARE 
    t_type_court VARCHAR(50);
    t_cat_billet VARCHAR(50);
    t_prix DECIMAL(8,2);
BEGIN
    -- On extrait d'abord le court et la catégorie pour la table prix 
    SELECT c.type_court, b.categorie INTO t_type_court, t_cat_billet
    FROM Billet b 
    JOIN Session s on b.id_session = s.id 
    JOIN Court c on s.id_court = c.id 
    WHERE b.id = NEW.id_billet;

    SELECT prix INTO t_prix
    FROM Prix 
    WHERE type_court = t_type_court AND categorie = t_cat_billet;

    IF NEW.prix != t_prix THEN
        RAISE EXCEPTION 'Le prix payé (%.2f) ne correspond pas au prix attendu (%.2f)', NEW.prix, t_prix;
    END IF;

    RETURN NEW;
END; 
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_prix_billet 
BEFORE INSERT ON Achat
FOR EACH ROW 
EXECUTE FUNCTION verifier_prix_billet();


-- verifie si la date de revente se passe bien avant le debut de la session 
CREATE OR REPLACE FUNCTION verifier_date_revente()
RETURNS TRIGGER AS $$
DECLARE
    date_session DATE;
BEGIN
    SELECT s.date INTO date_session
    FROM Session s
    JOIN Billet b ON s.id = b.id_session
    WHERE b.id = NEW.id_billet;
    
    IF CURRENT_DATE >= date_session THEN
        RAISE EXCEPTION 'Impossible de revendre un billet après le début de la session';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_date_revente
BEFORE INSERT ON Revente
FOR EACH ROW
EXECUTE FUNCTION verifier_date_revente();


-- On vérifie que le prix de revente est bien celui fixé par la FFT (disons 50% du prix initial)
CREATE OR REPLACE FUNCTION verifier_prix_revente()
RETURNS TRIGGER AS $$
DECLARE
    prix_initial DECIMAL(8,2);
BEGIN
    SELECT a.prix INTO prix_initial
    FROM Achat a
    WHERE a.id_billet = NEW.id_billet AND a.id_utilisateur = NEW.id_revendeur;

    IF prix_initial IS NULL THEN
        RAISE EXCEPTION 'Achat original introuvable pour l''utilisateur % et le billet %', NEW.id_revendeur, NEW.id_billet;
    END IF;

    IF NEW.prix <> ROUND(prix_initial * 0.5, 2) THEN
        RAISE EXCEPTION 'Le prix de revente doit être exactement 50%% du prix initial (%.2f)', prix_initial * 0.5;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_prix_revente
BEFORE INSERT ON Revente
FOR EACH ROW
EXECUTE FUNCTION verifier_prix_revente();


-- verifie si un billet a déjà été acheté
CREATE OR REPLACE FUNCTION verifier_billet_deja_achete()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM Achat
        WHERE id_billet = NEW.id_billet
    ) THEN
        RAISE EXCEPTION 'Le billet % a déjà été acheté par un autre utilisateur.', NEW.id_billet;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_billet_deja_achete
BEFORE INSERT ON Achat
FOR EACH ROW
EXECUTE FUNCTION verifier_billet_deja_achete();



-- trigger controle_temps donné dans le sujet
CREATE OR REPLACE FUNCTION controle_temps() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.jour < OLD.jour THEN 
            RAISE EXCEPTION 'Impossible de revenir en arriere dans le temps';
        ELSIF NEW.jour = OLD.jour AND NEW.heure < OLD.heure THEN 
            RAISE EXCEPTION 'Impossible de revenir en arriere dans le temps';
        END IF;
    ELSIF TG_OP = 'INSERT' THEN
        IF (SELECT COUNT(*) FROM Temps) > 0 THEN 
            RAISE EXCEPTION 'Il ne peut y avoir qu''un seul enregistrement de temps';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER controle_temps_trigger BEFORE UPDATE OR INSERT ON Temps
FOR EACH ROW
EXECUTE PROCEDURE controle_temps();
