@@../sql/garde_projet.sql
-- TEST du cout de l'index IX_COMMANDES_CLIENT_DATE_ID.
-- Executer une fois AVANT sa creation, puis UNE FOIS APRES.
-- Insere 10 000 commandes SYNTHETIQUES distinctes puis ROLLBACK.
-- Aucune donnee de test ne reste stockee apres execution correcte.
define validation_dml = NON
begin
 if upper('&validation_dml') <> 'OUI' then
  raise_application_error(-20090,'Mesure DML bloquee : validation explicite requise, voir docs/FINALISATION_TECHNIQUE.md');
 end if;
end;
/
SET SERVEROUTPUT ON SIZE UNLIMITED
spool preuves/03_optimisation/cout_index_insertion_&stamp..log create
DECLARE
 v_start TIMESTAMP WITH TIME ZONE;
 v_delta INTERVAL DAY TO SECOND;
 v_ms NUMBER;
 v_idx NUMBER;
 v_avant NUMBER; v_apres NUMBER; v_n NUMBER;
BEGIN
 SELECT COUNT(*) INTO v_avant FROM commandes;
 SELECT COUNT(*) INTO v_n FROM commandes WHERE id_commande BETWEEN 900000001 AND 900010000;
 IF v_n<>0 THEN raise_application_error(-20013,'Identifiants de test occupes'); END IF;
 SELECT COUNT(*) INTO v_n FROM user_triggers WHERE table_name='COMMANDES' AND status='ENABLED';
 IF v_n<>0 THEN raise_application_error(-20014,'Triggers actifs : revue necessaire'); END IF;
 SELECT COUNT(*) INTO v_n FROM clients WHERE id_client IN
 (SELECT 1+MOD(LEVEL*137,20000) FROM dual CONNECT BY LEVEL<=10000);
 IF v_n<>10000 THEN raise_application_error(-20015,'Parents absents'); END IF;
 SELECT COUNT(*) INTO v_idx FROM user_indexes
 WHERE index_name = 'IX_COMMANDES_CLIENT_DATE_ID';
 IF v_idx>0 THEN
 SELECT COUNT(*) INTO v_n FROM user_indexes WHERE index_name='IX_COMMANDES_CLIENT_DATE_ID'
 AND status='VALID' AND visibility='VISIBLE';
 IF v_n<>1 THEN raise_application_error(-20016,'Index non valide ou invisible'); END IF;
 END IF;
 FOR repetition IN 0..5 LOOP
 SAVEPOINT cout;
 v_start:=SYSTIMESTAMP;
 INSERT INTO commandes(id_commande,id_client,date_commande,statut)
 SELECT 900000000+LEVEL,1+MOD(LEVEL*137,20000),
        DATE '2026-01-01' + MOD(LEVEL,15),'PAYEE'
 FROM dual CONNECT BY LEVEL<=10000;
 v_delta:=SYSTIMESTAMP-v_start;
 v_ms:=EXTRACT(DAY FROM v_delta)*86400000
      +EXTRACT(HOUR FROM v_delta)*3600000
      +EXTRACT(MINUTE FROM v_delta)*60000
      +EXTRACT(SECOND FROM v_delta)*1000;
 IF SQL%ROWCOUNT <> 10000 THEN raise_application_error(-20012,'Lot incomplet'); END IF;
 IF repetition>0 THEN DBMS_OUTPUT.PUT_LINE('INSERT_10000_COMMANDES;ms='||ROUND(v_ms,3)
   ||';index_present='||CASE WHEN v_idx > 0 THEN 'OUI' ELSE 'NON' END);
 END IF;
 ROLLBACK TO cout;
 END LOOP;
 SELECT COUNT(*) INTO v_apres FROM commandes;
 SELECT COUNT(*) INTO v_n FROM commandes WHERE id_commande BETWEEN 900000001 AND 900010000;
 IF v_avant<>v_apres OR v_n<>0 THEN raise_application_error(-20017,'Controle apres rollback non conforme'); END IF;
 DBMS_OUTPUT.PUT_LINE('CONTROLE_INDEX;avant='||v_avant||';apres='||v_apres||';residus='||v_n);
EXCEPTION WHEN OTHERS THEN
 ROLLBACK;
 RAISE;
END;
/
-- En cas de divergence, controler l'existence et la taille de l'index :
SELECT index_name, ROUND(s.bytes/1024/1024,2) mo
FROM user_indexes i LEFT JOIN user_segments s ON s.segment_name=i.index_name
WHERE index_name='IX_COMMANDES_CLIENT_DATE_ID';
SPOOL OFF
