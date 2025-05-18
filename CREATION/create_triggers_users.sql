DROP TRIGGER IF EXISTS trigger_verif_disjoint_presidents ON PresidentsClub;
DROP TRIGGER IF EXISTS trigger_verif_disjoint_licencies ON LicenciesFFT;
DROP TRIGGER IF EXISTS trigger_verif_disjoint_handicap ON Handicap;
DROP TRIGGER IF EXISTS trigger_verif_disjoint_premium ON UtilisateursPremium;
DROP TRIGGER IF EXISTS trigger_verif_disjoint_gpublic ON GrandPublic;

-- verifie si un utilisateur appartient à une seule catégorie sur les 5
CREATE OR REPLACE FUNCTION verifier_categories_disjointes()
RETURNS TRIGGER AS $$
DECLARE
    t_nb_categories INT;
BEGIN
    SELECT COUNT(*) INTO t_nb_categories
    FROM (
        SELECT 1 FROM PresidentsClub WHERE id = NEW.id
        UNION ALL
        SELECT 1 FROM LicenciesFFT WHERE id = NEW.id
        UNION ALL
        SELECT 1 FROM Handicap WHERE id = NEW.id
        UNION ALL
        SELECT 1 FROM UtilisateursPremium WHERE id = NEW.id
        UNION ALL
        SELECT 1 FROM GrandPublic WHERE id = NEW.id
    ) AS categories;
    
    IF t_nb_categories > 1 THEN
        RAISE EXCEPTION 'Un utilisateur ne peut appartenir qu''à une seule catégorie (PresidentsClub, LicenciesFFT, Handicap, UtilisateursPremium ou GrandPublic)';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_verif_disjoint_presidents
AFTER INSERT OR UPDATE ON PresidentsClub
FOR EACH ROW EXECUTE FUNCTION verifier_categories_disjointes();

CREATE TRIGGER trigger_verif_disjoint_licencies
AFTER INSERT OR UPDATE ON LicenciesFFT
FOR EACH ROW EXECUTE FUNCTION verifier_categories_disjointes();

CREATE TRIGGER trigger_verif_disjoint_handicap
AFTER INSERT OR UPDATE ON Handicap
FOR EACH ROW EXECUTE FUNCTION verifier_categories_disjointes();

CREATE TRIGGER trigger_verif_disjoint_premium
AFTER INSERT OR UPDATE ON UtilisateursPremium
FOR EACH ROW EXECUTE FUNCTION verifier_categories_disjointes();

CREATE TRIGGER trigger_verif_disjoint_gpublic
AFTER INSERT OR UPDATE ON GrandPublic
FOR EACH ROW EXECUTE FUNCTION verifier_categories_disjointes();