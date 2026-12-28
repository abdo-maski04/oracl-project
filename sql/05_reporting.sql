-- Creer sous APP_OWNER1 apres schema. Vue de synthese sans PII.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE OR REPLACE VIEW v_report_commandes AS
SELECT id_commande,id_client,date_commande,statut FROM commandes;
CREATE OR REPLACE VIEW v_report_lignes AS
SELECT id_commande,id_produit,quantite,prix_unitaire FROM lignes_commande;
CREATE OR REPLACE VIEW v_report_produits AS
SELECT id_produit,id_categorie,nom,prix_courant FROM produits;
CREATE OR REPLACE VIEW v_report_categories AS
SELECT id_categorie,nom FROM categories;
CREATE OR REPLACE VIEW v_report_clients_anonymes AS
SELECT id_client
FROM clients;
PROMPT 5 vues de reporting creees. Aucune table CLIENTS n'est accordee au role de reporting.
