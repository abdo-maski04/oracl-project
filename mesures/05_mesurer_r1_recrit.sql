@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID' and table_name='COMMANDES' and status='VALID' and visibility='VISIBLE';
 if n<>1 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
-- Meme criteres de mesure, mais R1 reecrite. 1 chauffe + 5 repetitions.
SET SERVEROUTPUT ON SIZE UNLIMITED
spool preuves/03_optimisation/chrono_r1_recrit_&stamp..log create
DECLARE
  v_cl NUMBER;v_rows NUMBER;v_sum NUMBER;
  v_start TIMESTAMP WITH TIME ZONE;
  v_delta INTERVAL DAY TO SECOND;v_ms NUMBER;
BEGIN
 FOR k IN 1..2 LOOP
   v_cl:=CASE k WHEN 1 THEN 51 ELSE 18404 END;
   FOR i IN 0..5 LOOP
     v_rows:=0;v_sum:=0;v_start:=SYSTIMESTAMP;
     FOR x IN (
       SELECT c.id_commande,c.date_commande,c.statut,
         SUM(l.quantite*l.prix_unitaire) total
       FROM (
         SELECT id_commande,date_commande,statut FROM commandes
         WHERE id_client=v_cl AND date_commande>=DATE '2025-01-01'
           AND date_commande<DATE '2026-01-01'
         ORDER BY date_commande DESC,id_commande DESC FETCH FIRST 20 ROWS ONLY
       ) c JOIN lignes_commande l ON l.id_commande=c.id_commande
       GROUP BY c.id_commande,c.date_commande,c.statut
       ORDER BY c.date_commande DESC,c.id_commande DESC
     ) LOOP v_rows:=v_rows+1;v_sum:=v_sum+x.total; END LOOP;
     v_delta:=SYSTIMESTAMP-v_start;
     v_ms:=EXTRACT(DAY FROM v_delta)*86400000
          +EXTRACT(HOUR FROM v_delta)*3600000
          +EXTRACT(MINUTE FROM v_delta)*60000
          +EXTRACT(SECOND FROM v_delta)*1000;
     IF i>0 THEN
       DBMS_OUTPUT.PUT_LINE('R1_REWRITE;'||v_cl||';'||i||';'||ROUND(v_ms,3)
         ||';'||v_rows||';'||v_sum);
     END IF;
   END LOOP;
 END LOOP;
END;
/
SPOOL OFF
