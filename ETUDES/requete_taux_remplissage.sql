-- Montre les sessions avec le taux de remplissage le plus faible
SELECT 
    s.id AS session_id,
    c.nom AS court,
    s.date,
    s.type_session,
    COUNT(a.id_billet) AS billets_vendus,
    s.places AS capacite,
    (COUNT(a.id_billet)::FLOAT / s.places) * 100 AS taux_remplissage
FROM Session s
JOIN Court c ON s.id_court = c.id
LEFT JOIN Billet b ON s.id = b.id_session
LEFT JOIN Achat a ON b.id = a.id_billet
GROUP BY s.id, c.nom
HAVING COUNT(a.id_billet) < s.places * 0.7  -- Moins de 70% de remplissage
ORDER BY taux_remplissage ASC;