@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID' and table_name='COMMANDES' and status='VALID' and visibility='VISIBLE';
 if n<>1 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
-- Phase B uniquement. Reference deja conservee.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET TIMING ON
SET LINESIZE 200
spool preuves/03_optimisation/chrono_index_&stamp..log create
DECLARE
 v_start TIMESTAMP WITH TIME ZONE;
 v_delta INTERVAL DAY TO SECOND;
 v_ms NUMBER;
 v_nb NUMBER;
 v_somme NUMBER;
 v_begin DATE;
 v_end DATE;
 v_cl NUMBER;
 PROCEDURE emit(p_case VARCHAR2,p_pass NUMBER) IS
 BEGIN
   v_delta:=SYSTIMESTAMP-v_start;
   v_ms:=EXTRACT(DAY FROM v_delta)*86400000
        +EXTRACT(HOUR FROM v_delta)*3600000
        +EXTRACT(MINUTE FROM v_delta)*60000
        +EXTRACT(SECOND FROM v_delta)*1000;
   IF p_pass>0 THEN
     DBMS_OUTPUT.PUT_LINE('MESURE;'||p_case||';'||p_pass||';'
       ||TO_CHAR(ROUND(v_ms,3),'FM9999999990D000','NLS_NUMERIC_CHARACTERS=''.,''')
       ||';'||v_nb||';'||TO_CHAR(v_somme));
   END IF;
 END;
BEGIN
 DBMS_OUTPUT.PUT_LINE('MESURE;cas;execution;ms;lignes;checksum');
 FOR scenario IN 1..5 LOOP
   IF scenario=1 THEN v_cl:=51;v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSIF scenario=2 THEN v_cl:=18404;v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSIF scenario=3 THEN v_begin:=DATE '2025-11-01';v_end:=DATE '2025-12-01';
   ELSIF scenario=4 THEN v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSE v_begin:=DATE '2025-10-01';v_end:=DATE '2026-01-01'; END IF;
   FOR rep IN 0..5 LOOP
     v_nb:=0;v_somme:=0;v_start:=SYSTIMESTAMP;
     IF scenario IN (1,2) THEN
       FOR x IN (
         SELECT c.id_commande,c.date_commande,c.statut,
                SUM(l.quantite*l.prix_unitaire) total
         FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
         WHERE c.id_client=v_cl
         AND c.date_commande>=v_begin AND c.date_commande<v_end
         GROUP BY c.id_commande,c.date_commande,c.statut
         ORDER BY c.date_commande DESC,c.id_commande DESC
         FETCH FIRST 20 ROWS ONLY
       ) LOOP v_nb:=v_nb+1; v_somme:=v_somme+x.total; END LOOP;
     ELSIF scenario IN (3,4) THEN
       FOR x IN (
         SELECT TRUNC(c.date_commande,'MM') mois,p.id_categorie,
                SUM(l.quantite*l.prix_unitaire) total
         FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
         JOIN produits p ON p.id_produit=l.id_produit
         WHERE c.statut <> 'ANNULEE'
         AND c.date_commande>=v_begin AND c.date_commande<v_end
         GROUP BY TRUNC(c.date_commande,'MM'),p.id_categorie
         ORDER BY mois,p.id_categorie
       ) LOOP v_nb:=v_nb+1;v_somme:=v_somme+x.total; END LOOP;
     ELSE
       FOR x IN (
         SELECT p.id_produit,p.nom,SUM(l.quantite) total
         FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
         JOIN produits p ON p.id_produit=l.id_produit
         WHERE c.statut <> 'ANNULEE'
         AND c.date_commande>=v_begin AND c.date_commande<v_end
         GROUP BY p.id_produit,p.nom ORDER BY total DESC,p.id_produit ASC
         FETCH FIRST 10 ROWS ONLY
       ) LOOP v_nb:=v_nb+1;v_somme:=v_somme+x.total; END LOOP;
     END IF;
     emit(CASE scenario WHEN 1 THEN 'R1_GROS' WHEN 2 THEN 'R1_TYP'
          WHEN 3 THEN 'R2_1MOIS' WHEN 4 THEN 'R2_12MOIS'
          ELSE 'R3_3MOIS' END,rep);
   END LOOP;
 END LOOP;
END;
/
SPOOL OFF
