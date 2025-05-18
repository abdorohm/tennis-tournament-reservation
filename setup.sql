SET SEARCH_PATH TO bdav;
DO $$
BEGIN
    RAISE NOTICE 'Chargement des tables...';
END $$;
\cd CREATION
\i create_table.sql
\i create_triggers.sql
\i create_triggers_users.sql
\i insert_data.sql
\cd .. 
\cd ETUDES
\i fonctions.sql
\i test_date_achat_presidents.sql 
\i test_limites_billets.sql 
\i test_achat_deja_effectue.sql
\i test_connexion.sql
\i test_annulation.sql
\i test_purge.sql
\cd .. 