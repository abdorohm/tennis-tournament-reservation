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
