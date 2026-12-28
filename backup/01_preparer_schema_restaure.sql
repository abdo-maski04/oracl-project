-- Proposition uniquement. Ne creer aucun compte sans validation du DBA.
select username,account_status from dba_users where username='APP_RESTORE';
select count(*) as objets_existants from dba_objects where owner='APP_RESTORE';
-- Apres autorisation uniquement, sur une cible vide et un TS_REPRISE distinct dimensionne :
-- CREATE USER APP_RESTORE NO AUTHENTICATION DEFAULT TABLESPACE TS_REPRISE
-- TEMPORARY TABLESPACE TEMP QUOTA 512M ON TS_REPRISE ACCOUNT LOCK;
