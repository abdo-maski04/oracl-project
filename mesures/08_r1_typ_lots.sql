-- Essai de precision facultatif, en lecture seule. Aucun DDL ni DML.
whenever sqlerror exit failure rollback
set transaction read only;
@@../sql/garde_projet.sql
spool preuves/03_optimisation/r1_typ_lots_&stamp..log create
declare
 v_cl constant number := 18404;
 v_begin constant date := date '2025-01-01';
 v_end constant date := date '2026-01-01';
 v_taille constant pls_integer := 100;
 v_nb number;
 v_somme number;
 v_start timestamp with time zone;
 v_delta interval day to second;
 v_ms number;
begin
 dbms_output.put_line('R1_TYP_LOT;passage;executions;ms_lot;ms_moyenne;qualite');
 for lot in 0..5 loop
   v_start:=systimestamp;
   for repetition in 1..v_taille loop
     v_nb:=0;
     v_somme:=0;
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
     if v_nb<>4 or v_somme is null or v_somme<>3352.56 then
       raise_application_error(-20081,'R1_TYP divergent de la reference');
     end if;
   end loop;
   v_delta:=systimestamp-v_start;
   v_ms:=extract(day from v_delta)*86400000 + extract(hour from v_delta)*3600000
        +extract(minute from v_delta)*60000 + extract(second from v_delta)*1000;
   if v_ms<0 then raise_application_error(-20082,'Duree negative'); end if;
   if lot>0 then
     dbms_output.put_line('R1_TYP_LOT;'||lot||';'||v_taille||';'||v_ms||';'||(v_ms/v_taille)
       ||';'||case when v_ms=0 then 'SOUS_RESOLUTION' else 'MOYENNE_PAR_LOT' end);
   end if;
 end loop;
end;
/
spool off
exit success rollback
