-- Compteurs de session, separes du chronometrage de reference.
-- Aucun GRANT automatique. Les deux vues de performance peuvent etre interdites.
@@../sql/garde_projet.sql
set sqlblanklines on
spool preuves/03_optimisation/lectures_&stamp..log create
declare
 v_nb number; v_somme number; v_begin date; v_end date; v_cl number;
 v_start number; v_diff number; v_stat number;
 function lectures return number is
   v number;
 begin
   execute immediate 'select value from v$mystat where statistic#=:n' into v using v_stat;
   return v;
 end;
begin
 begin
   execute immediate 'select statistic# from v$statname where name=''session logical reads''' into v_stat;
   v_start:=lectures;
 exception when others then
   if sqlcode not in (-942,-1031,100) then raise; end if;
   dbms_output.put_line('LECTURES_INDISPONIBLES;'||sqlcode);
   return;
 end;
 FOR scenario IN 1..5 LOOP
   IF scenario=1 THEN v_cl:=51;v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSIF scenario=2 THEN v_cl:=18404;v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSIF scenario=3 THEN v_begin:=DATE '2025-11-01';v_end:=DATE '2025-12-01';
   ELSIF scenario=4 THEN v_begin:=DATE '2025-01-01';v_end:=DATE '2026-01-01';
   ELSE v_begin:=DATE '2025-10-01';v_end:=DATE '2026-01-01'; END IF;
   FOR rep IN 0..5 LOOP
     v_nb:=0;v_somme:=0;v_start:=lectures;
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
     v_diff:=lectures-v_start;
     if rep>0 then
       dbms_output.put_line('LECTURES;'||scenario||';'||rep||';'||v_diff||';'||v_nb||';'||v_somme);
     end if;
   end loop;
 end loop;
end;
/
spool off
