@@../sql/garde_projet.sql
-- APP_OWNER1. Mesurer une fois politique POL_INSERT_LIGNES_ECOM OFF,
-- puis une fois ON (activee par DBA). NE PAS MELANGER avec les mesures index.
-- 10 000 parents et 10 000 lignes dans une transaction, rollback final.
-- Un INSERT ... SELECT est une instruction SQL; l'audit n'ecrit pas
-- necessairement 10 000 traces, meme si 10 000 lignes sont inserees.
SET SERVEROUTPUT ON SIZE UNLIMITED
spool preuves/04_securite/cout_audit_10000_lignes_&stamp..log create
DECLARE
  v_t0 TIMESTAMP WITH TIME ZONE;
  v_dt INTERVAL DAY TO SECOND;
  v_ms NUMBER;
BEGIN
  INSERT INTO commandes(id_commande,id_client,date_commande,statut)
  SELECT 910000000+LEVEL,1+MOD(LEVEL*13,20000),DATE '2026-01-01','PAYEE'
  FROM dual CONNECT BY LEVEL<=10000;
  v_t0:=SYSTIMESTAMP;
  INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
  SELECT 910000000+LEVEL,1+MOD(LEVEL*17,5000),1,25
  FROM dual CONNECT BY LEVEL<=10000;
  v_dt:=SYSTIMESTAMP-v_t0;
  v_ms:=EXTRACT(DAY FROM v_dt)*86400000
      +EXTRACT(HOUR FROM v_dt)*3600000
      +EXTRACT(MINUTE FROM v_dt)*60000
      +EXTRACT(SECOND FROM v_dt)*1000;
  DBMS_OUTPUT.PUT_LINE('INSERT 10000 lignes, millisecondes='||ROUND(v_ms,3));
  ROLLBACK;
END;
/
SPOOL OFF

exit success rollback
