DROP TRIGGER IF EXISTS trigger_verifier_age ON Tirage_au_sort;
DROP TRIGGER IF EXISTS trigger_verifier_tirage_avant_achat ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_date_achat ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_nb_billets ON Achat;


CREATE OR REPLACE FUNCTION verifier_age_tirage()
RETURNS TRIGGER AS $$
DECLARE
    date_naissance DATE;
    age_utilisateur INT;
BEGIN
    -- On récupère la date de naissance de l'utilisateur
    SELECT dateNaiss INTO date_naissance
    FROM Utilisateurs
    WHERE id = NEW.id_utilisateur;

    IF date_naissance IS NULL THEN
        RAISE EXCEPTION 'L utilisateur n existe pas ou ne possède pas de date de naissance';
    END IF;

    -- On calcule son age
    age_utilisateur := DATE_PART('year', NEW.dateTirage) - DATE_PART('year', date_naissance);

    -- Si son anniversaire n'est pas encore passée, c'est age - 1
    IF TO_CHAR(NEW.dateTirage, 'MMDD') < TO_CHAR(date_naissance, 'MMDD') THEN
        age_utilisateur := age_utilisateur - 1;
    END IF;

    IF age_utilisateur < 15 THEN
        RAISE EXCEPTION 'L''utilisateur doit avoir au moins 15 ans pour participer au tirage au sort';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trigger_verifier_age
BEFORE INSERT OR UPDATE ON Tirage_au_sort
FOR EACH ROW
EXECUTE FUNCTION verifier_age_tirage();


CREATE OR REPLACE FUNCTION verifier_reservation_gpublic()
RETURNS TRIGGER AS $$
DECLARE
    t_statut VARCHAR(20);
BEGIN
    -- On regarde si l'utilisateur est un grand public 
    IF EXISTS(SELECT 1 FROM GrandPublic WHERE GrandPublic.id = NEW.id_utilisateur) THEN
        SELECT statut INTO t_statut 
        FROM Tirage_au_sort
        WHERE id_utilisateur = NEW.id_utilisateur;

        IF t_statut IS NULL OR t_statut != 'gagnant' THEN
            RAISE EXCEPTION ' Utilisateur grand public doit avoir été tiré au sort pour pouvoir réserver';
        END IF;
    END IF;

    RETURN NEW;

END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_tirage_avant_achat
BEFORE INSERT OR UPDATE ON Achat
FOR EACH ROW
EXECUTE FUNCTION verifier_reservation_gpublic();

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


/* CREATE OR REPLACE FUNCTION verifier_nb_billets()
RETURNS TRIGGER AS $$
DECLARE
    t_type_court VARCHAR(20);
    t_limite_billet INT;
    t_date_billet DATE;
    t_restriction_id INT;
    t_restriction_max INT;
    t_nb_achats INT;

BEGIN
    -- On extrait la date pour connaître plus tard ses restrictions
    SELECT date INTO t_date_billet
    FROM Billet
    WHERE id = NEW.id_billet;

    -- On regarde le type de court associé à un billet
    SELECT type_court INTO t_type_court
    FROM Billet b 
    JOIN Court_Session cs ON b.id_session = cs.id_session
    JOIN Court c ON c.id = cs.id_court
    WHERE b.id = NEW.id_billet
    LIMIT 1;

    -- On vérifie s'il existe une restriction applicable
    SELECT id, nbMaxBillets INTO t_restriction_id, t_restriction_max
    FROM Restriction
    WHERE date_debut <= t_date_billet AND date_fin >= t_date_billet
      AND EXISTS (
        SELECT 1 FROM Prix WHERE Prix.type_court = t_type_court
      )
    ORDER BY date_debut DESC
    LIMIT 1;

    IF t_restriction_id IS NULL THEN
        RAISE EXCEPTION 'Aucune restriction trouvée pour cette date et ce type de court';
    END IF;

    -- Et on compte le nombre de billets déjà achetés pour cette restriction
    SELECT COUNT(*) INTO t_nb_achats
    FROM Achat a
    JOIN Billet b ON b.id = a.id_billet
    JOIN Court_Session cs ON cs.id_session = b.id_session
    JOIN Court c ON c.id = cs.id_court
    WHERE a.id_utilisateur = NEW.id_utilisateur
      AND b.date BETWEEN (SELECT date_debut FROM Restriction WHERE id = restriction_id)
                     AND (SELECT date_fin FROM Restriction WHERE id = restriction_id)
      AND c.typeCourt = court_type;

    IF nb_achats >= restriction_max THEN
        RAISE EXCEPTION 'Limite de billets atteinte pour ce type de court durant cette période';
    END IF;

    RETURN NEW;


END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verifier_nb_billets 
BEFORE INSERT ON Achat
FOR EACH ROW 
EXECUTE FUNCTION verifier_nb_billets(); */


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
    JOIN Court_Session cs ON s.id = cs.id_session
    JOIN Court c ON cs.id_court = c.id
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
    JOIN Court_Session cs ON s.id = cs.id_session
    JOIN Court c ON cs.id_court = c.id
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