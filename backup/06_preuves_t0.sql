-- Lecture seule. Session habilitee a lire les deux schemas et le dictionnaire.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set serveroutput on size unlimited verify off echo off linesize 240
begin
 if upper(sys_context('USERENV','DB_NAME'))<>'ORCL' then
 raise_application_error(-20030,'ORCL attendu'); end if;
end;
/
set transaction read only;
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/05_reprise/verification_t0_&stamp..log create
select systimestamp instant_verification from dual;
declare
 a number; b number; d number; e number; total_a number:=0; total_b number:=0;
begin
 for t in (select 'CLIENTS' nom from dual union all select 'CATEGORIES' from dual
 union all select 'PRODUITS' from dual union all select 'COMMANDES' from dual
 union all select 'LIGNES_COMMANDE' from dual) loop
 execute immediate 'select count(*) from APP_OWNER1.'||t.nom into a;
 execute immediate 'select count(*) from APP_RESTORE.'||t.nom into b;
 execute immediate 'select count(*) from (select * from APP_OWNER1.'||t.nom||' minus select * from APP_RESTORE.'||t.nom||')' into d;
 execute immediate 'select count(*) from (select * from APP_RESTORE.'||t.nom||' minus select * from APP_OWNER1.'||t.nom||')' into e;
 dbms_output.put_line('T0;'||t.nom||';'||a||';'||b||';'||d||';'||e);
 total_a:=total_a+a; total_b:=total_b+b;
 end loop;
 dbms_output.put_line('TOTAL;'||total_a||';'||total_b);
end;
/
select owner,table_name,constraint_name,status,validated from all_constraints
where owner in ('APP_OWNER1','APP_RESTORE') and table_name in
 ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
order by owner,table_name,constraint_name;
select owner,segment_name,tablespace_name from dba_segments
where owner in ('APP_OWNER1','APP_RESTORE') order by owner,segment_name;
select 'APP_OWNER1' schema_controle,count(*) orphelines from APP_OWNER1.lignes_commande l
where not exists (select 1 from APP_OWNER1.commandes c where c.id_commande=l.id_commande);
select 'APP_RESTORE' schema_controle,count(*) orphelines from APP_RESTORE.lignes_commande l
where not exists (select 1 from APP_RESTORE.commandes c where c.id_commande=l.id_commande);
rollback;
spool off
exit success rollback
