DROP TRIGGER IF EXISTS trigger_verifier_age ON Tirage_au_sort;
DROP TRIGGER IF EXISTS trigger_verifier_tirage_avant_achat ON Achat;
DROP TRIGGER IF EXISTS trigger_verifier_date_achat ON Achat;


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
        RAISE EXCEPTION 'L achat d un billet ne peut plus effectué à l heure actuelle ';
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
BEGIN
    
END;
$$ LANGUAGE plpgsql;