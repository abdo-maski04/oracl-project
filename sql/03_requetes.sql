-- 03_requetes.sql -- R1 / R2 / R3 selon l'enonce, executables dans SQL*Plus.
-- Periodes semi-ouvertes : [date_debut, date_fin[.
-- Jeux de parametres : R1 gros client (51) puis petit client (18404),
-- R2 1 mois puis 12 mois ; R3 3 mois.
SET LINESIZE 200
SET PAGESIZE 100
SET TIMING ON
VAR date_debut VARCHAR2(10)
VAR date_fin VARCHAR2(10)
VAR id_client NUMBER
EXEC :date_debut := '2025-01-01';
EXEC :date_fin   := '2026-01-01';
EXEC :id_client  := 51;

PROMPT ==== R1 historique des 20 commandes recentes ====
SELECT c.id_commande, c.date_commande, c.statut,
       SUM(l.quantite * l.prix_unitaire) AS montant_total
FROM commandes c
JOIN lignes_commande l ON l.id_commande = c.id_commande
WHERE c.id_client = :id_client
  AND c.date_commande >= TO_DATE(:date_debut, 'YYYY-MM-DD')
  AND c.date_commande <  TO_DATE(:date_fin, 'YYYY-MM-DD')
GROUP BY c.id_commande, c.date_commande, c.statut
ORDER BY c.date_commande DESC, c.id_commande DESC
FETCH FIRST 20 ROWS ONLY;

PROMPT ==== R2 montant des ventes par mois et categorie, hors annulees ====
SELECT TRUNC(c.date_commande, 'MM') AS mois,
       ca.id_categorie, ca.nom AS categorie,
       ROUND(SUM(l.quantite * l.prix_unitaire), 2) AS chiffre_affaires
FROM commandes c
JOIN lignes_commande l ON l.id_commande = c.id_commande
JOIN produits p ON p.id_produit = l.id_produit
JOIN categories ca ON ca.id_categorie = p.id_categorie
WHERE c.statut <> 'ANNULEE'
  AND c.date_commande >= TO_DATE(:date_debut, 'YYYY-MM-DD')
  AND c.date_commande <  TO_DATE(:date_fin, 'YYYY-MM-DD')
GROUP BY TRUNC(c.date_commande, 'MM'), ca.id_categorie, ca.nom
ORDER BY mois ASC, ca.id_categorie ASC;

PROMPT ==== R3 top 10 produits en quantite, hors annulees ====
EXEC :date_debut := '2025-10-01';
EXEC :date_fin := '2026-01-01';
SELECT p.id_produit, p.nom,
       SUM(l.quantite) AS quantite_totale
FROM commandes c
JOIN lignes_commande l ON l.id_commande = c.id_commande
JOIN produits p ON p.id_produit = l.id_produit
WHERE c.statut <> 'ANNULEE'
  AND c.date_commande >= TO_DATE(:date_debut, 'YYYY-MM-DD')
  AND c.date_commande <  TO_DATE(:date_fin, 'YYYY-MM-DD')
GROUP BY p.id_produit, p.nom
ORDER BY quantite_totale DESC, p.id_produit ASC
FETCH FIRST 10 ROWS ONLY;
