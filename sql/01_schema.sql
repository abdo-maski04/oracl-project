prompt Archive de provisionnement. Execution bloquee sur le projet installe.
exit failure rollback
-- 01_schema.sql -- Executer sous le proprietaire du schema applicatif.
-- Ne supprime aucune table existante. A executer sur un schema vide.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE TABLE clients (
    id_client       NUMBER(10) NOT NULL,
    nom             VARCHAR2(100) NOT NULL,
    email           VARCHAR2(180) NOT NULL,
    telephone       VARCHAR2(30),
    adresse         VARCHAR2(240),
    date_creation   DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_clients PRIMARY KEY (id_client),
    CONSTRAINT uq_clients_email UNIQUE (email)
);

CREATE TABLE categories (
    id_categorie NUMBER(10) NOT NULL,
    nom          VARCHAR2(80) NOT NULL,
    CONSTRAINT pk_categories PRIMARY KEY (id_categorie),
    CONSTRAINT uq_categories_nom UNIQUE (nom)
);

CREATE TABLE produits (
    id_produit     NUMBER(10) NOT NULL,
    id_categorie   NUMBER(10) NOT NULL,
    nom            VARCHAR2(120) NOT NULL,
    prix_courant   NUMBER(12,2) NOT NULL,
    CONSTRAINT pk_produits PRIMARY KEY (id_produit),
    CONSTRAINT fk_produits_categories FOREIGN KEY (id_categorie)
       REFERENCES categories(id_categorie),
    CONSTRAINT ck_produits_prix CHECK (prix_courant > 0)
);

CREATE TABLE commandes (
    id_commande     NUMBER(12) NOT NULL,
    id_client      NUMBER(10) NOT NULL,
    date_commande  DATE NOT NULL,
    statut         VARCHAR2(20) DEFAULT 'EN_ATTENTE' NOT NULL,
    CONSTRAINT pk_commandes PRIMARY KEY (id_commande),
    CONSTRAINT fk_commandes_clients FOREIGN KEY (id_client)
       REFERENCES clients(id_client),
    CONSTRAINT ck_commandes_statut CHECK
       (statut IN ('EN_ATTENTE','PAYEE','EXPEDIEE','LIVREE','ANNULEE'))
);

CREATE TABLE lignes_commande (
    id_commande    NUMBER(12) NOT NULL,
    id_produit     NUMBER(10) NOT NULL,
    quantite       NUMBER(8) NOT NULL,
    prix_unitaire  NUMBER(12,2) NOT NULL,
    CONSTRAINT pk_lignes_commande PRIMARY KEY (id_commande, id_produit),
    CONSTRAINT fk_lignes_commandes FOREIGN KEY (id_commande)
       REFERENCES commandes(id_commande),
    CONSTRAINT fk_lignes_produits FOREIGN KEY (id_produit)
       REFERENCES produits(id_produit),
    CONSTRAINT ck_lignes_quantite CHECK (quantite > 0 AND quantite = TRUNC(quantite)),
    CONSTRAINT ck_lignes_prix CHECK (prix_unitaire > 0)
);

-- Index des FK importantes non couverts par les cles primaires.
-- PK lignes_commande (id_commande, id_produit) couvre deja sa FK id_commande.
CREATE INDEX ix_produits_categorie ON produits(id_categorie);
CREATE INDEX ix_commandes_client ON commandes(id_client);
CREATE INDEX ix_lignes_produit ON lignes_commande(id_produit);

-- Choix de modelisation : pas de montant_total dans COMMANDES.
-- Toujours calcule depuis SUM(quantite * prix_unitaire), pour eviter incoherences.
PROMPT Schema cree avec succes.
