-- R1 rewrite: limite le nombre de commandes AVANT la jointure aux lignes.
-- Equivalente ici car CHAQUE commande du jeu a exactement 3 lignes.
-- L'equivalence doit etre verifiee avec le script 11_equivalence.sql.
VAR id_client NUMBER
VAR date_debut VARCHAR2(10)
VAR date_fin VARCHAR2(10)
EXEC :id_client:=51;
EXEC :date_debut:='2025-01-01';
EXEC :date_fin:='2026-01-01';
SELECT c.id_commande,c.date_commande,c.statut,
       SUM(l.quantite*l.prix_unitaire) montant_total
FROM (
  SELECT id_commande,date_commande,statut FROM commandes
  WHERE id_client=:id_client
    AND date_commande >= TO_DATE(:date_debut,'YYYY-MM-DD')
    AND date_commande < TO_DATE(:date_fin,'YYYY-MM-DD')
  ORDER BY date_commande DESC,id_commande DESC
  FETCH FIRST 20 ROWS ONLY
) c
JOIN lignes_commande l ON l.id_commande=c.id_commande
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC;
