-- Exigences du sujet + controle integrite des montants calcules.
SET LINESIZE 200
SET PAGESIZE 100
PROMPT === quantites par top 20% produits ===
SELECT ROUND(100 * SUM(CASE WHEN id_produit <= 1000 THEN quantite ELSE 0 END)
       / NULLIF(SUM(quantite),0),2) AS pct_top_20 FROM lignes_commande;
PROMPT === repartition des clients: quelques grands acheteurs ===
SELECT CASE WHEN id_client <= 100 THEN 'GRANDS' ELSE 'OCCASIONNELS' END groupe,
       COUNT(*) nb_commandes, ROUND(COUNT(*)/COUNT(DISTINCT id_client),2) moy_par_client
FROM commandes
GROUP BY CASE WHEN id_client <= 100 THEN 'GRANDS' ELSE 'OCCASIONNELS' END;
PROMPT === commandes sans lignes (attendu 0 dans les donnees du generateur) ===
SELECT COUNT(*) as nb_sans_lignes FROM commandes c
WHERE NOT EXISTS (SELECT 1 FROM lignes_commande l WHERE l.id_commande=c.id_commande);
PROMPT === validations contraintes, objets invalides ===
SELECT constraint_name,table_name,constraint_type,status,validated
FROM user_constraints WHERE table_name IN
('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
ORDER BY table_name,constraint_name;
SELECT object_name,object_type,status FROM user_objects
WHERE status <> 'VALID' ORDER BY object_type,object_name;
PROMPT === CA historique depuis lignes par mois (controle a reutiliser apres reprise) ===
SELECT TRUNC(c.date_commande,'MM') mois,
       SUM(l.quantite*l.prix_unitaire) total_historique
FROM commandes c JOIN lignes_commande l ON c.id_commande=l.id_commande
GROUP BY TRUNC(c.date_commande,'MM') ORDER BY mois;
