prompt Archive de provisionnement. Execution bloquee sur le projet installe.
exit failure rollback
-- 02_chargement.sql -- Generation deterministe (formules arithmetiques), Oracle 19c/23ai.
-- Volumes fixes de demonstration ; parametrables via les cinq variables ci-dessous.
-- IMPORTANT : utiliser sur des tables vides. Ne pas relancer sans vider le schema.
SET SERVEROUTPUT ON
SET TIMING ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
DEFINE N_CLIENTS = 20000
DEFINE N_CATEGORIES = 30
DEFINE N_PRODUITS = 5000
DEFINE N_COMMANDES = 200000
DEFINE N_LIGNES_PAR_COMMANDE = 3

PROMPT === Insertion categories ===
INSERT INTO categories (id_categorie, nom)
SELECT LEVEL, 'Categorie_' || TO_CHAR(LEVEL, 'FM00')
FROM dual CONNECT BY LEVEL <= &N_CATEGORIES;
COMMIT;

PROMPT === Insertion clients ===
INSERT INTO clients (id_client, nom, email, telephone, adresse, date_creation)
SELECT LEVEL,
       'Client_' || TO_CHAR(LEVEL, 'FM000000'),
       'client' || TO_CHAR(LEVEL, 'FM000000') || '@example.test',
       '0600' || TO_CHAR(MOD(LEVEL * 73, 1000000), 'FM000000'),
       'Adresse fictive ' || LEVEL,
       DATE '2023-01-01' + MOD(LEVEL * 17, 365)
FROM dual CONNECT BY LEVEL <= &N_CLIENTS;
COMMIT;

PROMPT === Insertion produits ===
INSERT INTO produits (id_produit, id_categorie, nom, prix_courant)
SELECT LEVEL,
       1 + MOD(LEVEL * 7, &N_CATEGORIES),
       'Produit_' || TO_CHAR(LEVEL, 'FM00000'),
       ROUND(10 + MOD(LEVEL * 31, 20000) / 100, 2)
FROM dual CONNECT BY LEVEL <= &N_PRODUITS;
COMMIT;

PROMPT === Insertion commandes (pics en novembre/decembre) ===
INSERT INTO commandes (id_commande, id_client, date_commande, statut)
SELECT n,
       CASE WHEN MOD(n, 5) = 0 THEN 1 + MOD(n * 13, 100)
            ELSE 101 + MOD(n * 7919, &N_CLIENTS - 100) END,
       CASE WHEN MOD(n, 10) < 3 THEN
             CASE WHEN MOD(TRUNC(n / 10), 2) = 0
                  THEN DATE '2024-11-01' ELSE DATE '2025-11-01' END
             + MOD(n * 17, 61)
            ELSE DATE '2024-01-01' + MOD(n * 37, 731)
       END,
       CASE WHEN MOD(n, 20) = 0 THEN 'ANNULEE'
            WHEN MOD(n, 4) = 0 THEN 'EN_ATTENTE'
            WHEN MOD(n, 4) = 1 THEN 'PAYEE'
            WHEN MOD(n, 4) = 2 THEN 'EXPEDIEE'
            ELSE 'LIVREE' END
FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= &N_COMMANDES);
COMMIT;

PROMPT === Insertion 3 lignes par commande, prix historique distinct ===
INSERT INTO lignes_commande (id_commande, id_produit, quantite, prix_unitaire)
SELECT s.id_commande, p.id_produit,
       1 + MOD(s.id_commande + s.numero_ligne * 11, 6),
       ROUND(p.prix_courant * CASE WHEN MOD(s.id_commande, 12) = 0
                                   THEN 0.90 ELSE 1 END, 2)
FROM (
    SELECT c.id_commande, x.numero_ligne,
           CASE WHEN MOD(c.id_commande, 5) < 4
                THEN 1 + MOD(c.id_commande * 71 + x.numero_ligne * 787, 1000)
                ELSE 1001 + MOD(c.id_commande * 131 + x.numero_ligne * 487, &N_PRODUITS - 1000)
           END AS produit_calcule
    FROM commandes c
    CROSS JOIN (SELECT LEVEL AS numero_ligne FROM dual CONNECT BY LEVEL <= &N_LIGNES_PAR_COMMANDE) x
) s
JOIN produits p ON p.id_produit = s.produit_calcule;
COMMIT;

BEGIN
  DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER, cascade => TRUE);
END;
/
PROMPT === Comptages obtenus ===
SELECT 'CLIENTS' table_name, COUNT(*) nb FROM clients
UNION ALL SELECT 'CATEGORIES', COUNT(*) FROM categories
UNION ALL SELECT 'PRODUITS', COUNT(*) FROM produits
UNION ALL SELECT 'COMMANDES', COUNT(*) FROM commandes
UNION ALL SELECT 'LIGNES_COMMANDE', COUNT(*) FROM lignes_commande;
PROMPT Chargement termine. Mesurez duree, taille et repartitions.
