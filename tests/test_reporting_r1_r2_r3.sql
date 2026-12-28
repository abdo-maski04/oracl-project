-- Connecter avec APP_REPORTING sur ORCL (seulement des vues) : prouver R1/R2/R3.
SET LINESIZE 200
PROMPT R1
SELECT c.id_commande,c.date_commande,c.statut,
       SUM(l.quantite*l.prix_unitaire) montant_total
FROM APP_OWNER1.V_REPORT_COMMANDES c JOIN APP_OWNER1.V_REPORT_LIGNES l
ON l.id_commande=c.id_commande
WHERE c.id_client=51 AND c.date_commande >= DATE '2025-01-01'
AND c.date_commande < DATE '2026-01-01'
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC
FETCH FIRST 20 ROWS ONLY;
PROMPT R2
SELECT TRUNC(c.date_commande,'MM') mois,p.id_categorie,
       SUM(l.quantite*l.prix_unitaire) ca
FROM APP_OWNER1.V_REPORT_COMMANDES c
JOIN APP_OWNER1.V_REPORT_LIGNES l ON l.id_commande=c.id_commande
JOIN APP_OWNER1.V_REPORT_PRODUITS p ON p.id_produit=l.id_produit
WHERE c.statut <> 'ANNULEE'
AND c.date_commande >= DATE '2025-01-01' AND c.date_commande < DATE '2026-01-01'
GROUP BY TRUNC(c.date_commande,'MM'),p.id_categorie
ORDER BY mois,p.id_categorie;
PROMPT R3
SELECT p.id_produit,p.nom,SUM(l.quantite) quantite_totale
FROM APP_OWNER1.V_REPORT_COMMANDES c
JOIN APP_OWNER1.V_REPORT_LIGNES l ON l.id_commande=c.id_commande
JOIN APP_OWNER1.V_REPORT_PRODUITS p ON p.id_produit=l.id_produit
WHERE c.statut <> 'ANNULEE'
AND c.date_commande>=DATE '2025-10-01' AND c.date_commande<DATE '2026-01-01'
GROUP BY p.id_produit,p.nom ORDER BY quantite_totale DESC,p.id_produit
FETCH FIRST 10 ROWS ONLY;
