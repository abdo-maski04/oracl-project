@@../sql/garde_projet.sql
-- APP_OWNER1. Mesurer une fois politique POL_INSERT_LIGNES_ECOM OFF,
-- puis une fois ON (activee par DBA). NE PAS MELANGER avec les mesures index.
-- 10 000 parents et 10 000 lignes dans une transaction, rollback final.
-- Un INSERT ... SELECT est une instruction SQL; l'audit n'ecrit pas
-- necessairement 10 000 traces, meme si 10 000 lignes sont inserees.
define validation_dml = NON
begin
 if upper('&validation_dml') <> 'OUI' then
  raise_application_error(-20090,'Mesure DML bloquee : validation explicite requise, voir docs/FINALISATION_TECHNIQUE.md');
 end if;
end;
/
SET SERVEROUTPUT ON SIZE UNLIMITED
spool preuves/04_securite/cout_audit_10000_lignes_&stamp..log create
DECLARE
  v_t0 TIMESTAMP WITH TIME ZONE;
  v_dt INTERVAL DAY TO SECOND;
  v_ms NUMBER;
  v_c NUMBER; v_l NUMBER; v_n NUMBER; v_apres NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_c FROM commandes;
  SELECT COUNT(*) INTO v_l FROM lignes_commande;
  SELECT COUNT(*) INTO v_n FROM commandes WHERE id_commande BETWEEN 910000001 AND 910010000;
  IF v_n<>0 THEN raise_application_error(-20020,'Identifiants occupes'); END IF;
  SELECT COUNT(*) INTO v_n FROM user_triggers WHERE table_name IN ('COMMANDES','LIGNES_COMMANDE') AND status='ENABLED';
  IF v_n<>0 THEN raise_application_error(-20021,'Triggers actifs : revue necessaire'); END IF;
  SELECT COUNT(*) INTO v_n FROM clients WHERE id_client IN
   (SELECT 1+MOD(LEVEL*13,20000) FROM dual CONNECT BY LEVEL<=10000);
  IF v_n<>10000 THEN raise_application_error(-20022,'Clients absents'); END IF;
  SELECT COUNT(*) INTO v_n FROM produits WHERE id_produit IN
   (SELECT 1+MOD(LEVEL*17,5000) FROM dual CONNECT BY LEVEL<=10000);
  IF v_n<>5000 THEN raise_application_error(-20023,'Produits absents'); END IF;
  DBMS_OUTPUT.PUT_LINE('AUDIT_DEBUT;'||TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM')||';session='||SYS_CONTEXT('USERENV','SESSIONID'));
  INSERT INTO commandes(id_commande,id_client,date_commande,statut)
  SELECT 910000000+LEVEL,1+MOD(LEVEL*13,20000),DATE '2026-01-01','PAYEE'
  FROM dual CONNECT BY LEVEL<=10000;
  IF SQL%ROWCOUNT<>10000 THEN raise_application_error(-20027,'Lot parents incomplet'); END IF;
  v_t0:=SYSTIMESTAMP;
  INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
  SELECT 910000000+LEVEL,1+MOD(LEVEL*17,5000),1,25
  FROM dual CONNECT BY LEVEL<=10000;
  v_dt:=SYSTIMESTAMP-v_t0;
  IF SQL%ROWCOUNT<>10000 THEN raise_application_error(-20024,'Lot incomplet'); END IF;
  v_ms:=EXTRACT(DAY FROM v_dt)*86400000
      +EXTRACT(HOUR FROM v_dt)*3600000
      +EXTRACT(MINUTE FROM v_dt)*60000
      +EXTRACT(SECOND FROM v_dt)*1000;
  DBMS_OUTPUT.PUT_LINE('INSERT 10000 lignes, millisecondes='||ROUND(v_ms,3));
  ROLLBACK;
  SELECT COUNT(*) INTO v_apres FROM commandes;
  IF v_apres<>v_c THEN raise_application_error(-20025,'Comptage commandes divergent'); END IF;
  SELECT COUNT(*) INTO v_apres FROM lignes_commande;
  SELECT COUNT(*) INTO v_n FROM commandes WHERE id_commande BETWEEN 910000001 AND 910010000;
  IF v_apres<>v_l OR v_n<>0 THEN raise_application_error(-20026,'Controle apres rollback divergent'); END IF;
  DBMS_OUTPUT.PUT_LINE('AUDIT_FIN;'||TO_CHAR(SYSTIMESTAMP,'YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM'));
  DBMS_OUTPUT.PUT_LINE('CONTROLE_AUDIT;rollback=OK');
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;
  RAISE;
END;
/
SPOOL OFF

exit success rollback
