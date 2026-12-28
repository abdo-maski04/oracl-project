-- 04_verifications.sql -- Preuves a conserver dans le rapport.
SET LINESIZE 180
SET PAGESIZE 100
PROMPT === Comptages ===
SELECT 'CLIENTS' tbl, COUNT(*) nb FROM clients
UNION ALL SELECT 'CATEGORIES', COUNT(*) FROM categories
UNION ALL SELECT 'PRODUITS', COUNT(*) FROM produits
UNION ALL SELECT 'COMMANDES', COUNT(*) FROM commandes
UNION ALL SELECT 'LIGNES_COMMANDE', COUNT(*) FROM lignes_commande;
PROMPT === 5 pct annulees ===
SELECT statut, COUNT(*) nb,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) pct
FROM commandes GROUP BY statut ORDER BY statut;
PROMPT === Aucun doublon de produit par commande ===
SELECT id_commande, id_produit, COUNT(*) AS nombre
FROM lignes_commande
GROUP BY id_commande, id_produit
HAVING COUNT(*) > 1;
PROMPT === Aucune ligne orpheline ===
SELECT COUNT(*) AS lignes_orphelines
FROM lignes_commande l LEFT JOIN commandes c
ON l.id_commande = c.id_commande
WHERE c.id_commande IS NULL;
PROMPT === Periode de donnees ===
SELECT MIN(date_commande) AS premiere, MAX(date_commande) AS derniere FROM commandes;
PROMPT === Moyenne de lignes par commande ===
SELECT ROUND(AVG(nb_lignes), 2) AS moyenne_lignes
FROM (
    SELECT c.id_commande, COUNT(l.id_commande) AS nb_lignes
    FROM commandes c
    LEFT JOIN lignes_commande l ON l.id_commande = c.id_commande
    GROUP BY c.id_commande
);
PROMPT === Part des quantites pour les 20 pour cent de produits populaires ===
SELECT ROUND(100 * SUM(CASE WHEN id_produit <= 1000 THEN quantite ELSE 0 END)
             / SUM(quantite), 2) AS pourcentage_quantite_populaire
FROM lignes_commande;
PROMPT === Comparer activite periode forte vs autre ===
SELECT CASE WHEN EXTRACT(MONTH FROM date_commande) IN (11,12)
            THEN 'NOV_DEC' ELSE 'AUTRES' END AS periode,
       COUNT(*) AS commandes
FROM commandes
GROUP BY CASE WHEN EXTRACT(MONTH FROM date_commande) IN (11,12)
              THEN 'NOV_DEC' ELSE 'AUTRES' END;
PROMPT === Taille des segments accessibles ===
SELECT segment_name, segment_type,
       ROUND(SUM(bytes)/1024/1024,2) mo
FROM user_segments GROUP BY segment_name, segment_type
ORDER BY mo DESC;
