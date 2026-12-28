-- Archive du provisionnement initial APP_OWNER, incompatible avec le projet deja installe.
-- Controle actuel de APP_OWNER1 : admin/verifier_orcl19.sql.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off verify off define off
spool off
declare
 n number;
begin
 select count(*) into n from v$database where name='ORCL' and cdb='NO' and open_mode='READ WRITE' and database_role='PRIMARY';
 if n<>1 then raise_application_error(-20101,'Mauvaise cible'); end if;
 select count(*) into n from dba_tablespaces where status='ONLINE' and
 tablespace_name='TEMP' and contents='TEMPORARY';
 if n<>1 then raise_application_error(-20102,'TEMP incompatible'); end if;
 select count(*) into n from (select username nom from dba_users union all select role from dba_roles)
 where nom in ('APP_OWNER','APP_OPERATEUR','APP_REPORTING','APP_RESTORE','ROLE_REPORTING','ROLE_OPERATEUR');
 if n>0 then raise_application_error(-20103,'Nom deja utilise'); end if;
 select count(*) into n from dba_profiles where profile='PROFIL_APPLI';
 if n>0 then raise_application_error(-20104,'Profil existant'); end if;
 select count(*) into n from dba_objects where owner='SYS' and object_name='ORA12C_VERIFY_FUNCTION' and object_type='FUNCTION' and status='VALID';
 if n<>1 then raise_application_error(-20105,'Verification de mot de passe indisponible'); end if;
 select count(*) into n from session_privs where privilege in
 ('CREATE USER','ALTER USER','CREATE PROFILE','CREATE ROLE','GRANT ANY PRIVILEGE');
 if n<>5 then raise_application_error(-20108,'Droits administratifs a verifier'); end if;
 :controles_ok := 1;
end;
/
