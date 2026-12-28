@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID';
 if n<>0 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
spool preuves/03_optimisation/creation_index_&stamp..log create
-- EXPERIENCE B. Ne lancer QU'APRES les mesures de reference.
-- Garder tous les index de reference.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
CREATE INDEX ix_commandes_client_date_id
ON commandes(id_client, date_commande DESC, id_commande DESC);
BEGIN DBMS_STATS.GATHER_INDEX_STATS(ownname=>USER,indname=>'IX_COMMANDES_CLIENT_DATE_ID'); END;
/
SELECT segment_name, ROUND(bytes/1024/1024,2) Mo
FROM user_segments WHERE segment_name='IX_COMMANDES_CLIENT_DATE_ID';
spool off
