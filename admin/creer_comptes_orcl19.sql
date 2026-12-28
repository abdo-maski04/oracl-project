prompt Archive de provisionnement. Execution bloquee sur le projet installe.
exit failure rollback
-- Seul point de creation des trois comptes. Apres controle du datafile.
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
variable controles_ok number
execute :controles_ok := 0
@@preconditions_orcl19.sql
declare
 n number;
begin
 if nvl(:controles_ok,0)<>1 then raise_application_error(-20115,'Preconditions non validees'); end if;
 select count(*) into n from dba_tablespaces t join dba_data_files d
 on d.tablespace_name=t.tablespace_name
 where t.tablespace_name='TS_PROJET_ORACLE' and t.contents='PERMANENT'
 and t.status='ONLINE' and d.online_status='ONLINE' and d.autoextensible='NO'
 and d.bytes=576*1024*1024
 and upper(d.file_name)='C:\APP\ORACLE\ORADATA\ORCL\TS_PROJET_ORACLE01.DBF';
 if n<>1 then raise_application_error(-20113,'Datafile projet inattendu'); end if;
 select count(*) into n from (
 select tablespace_name from dba_segments union all select tablespace_name from dba_ts_quotas
 union all select default_tablespace from dba_users union all
 select tablespace_name from dba_data_files where upper(file_name)<>'C:\APP\ORACLE\ORADATA\ORCL\TS_PROJET_ORACLE01.DBF'
 ) where tablespace_name='TS_PROJET_ORACLE';
 if n<>0 then raise_application_error(-20114,'Tablespace deja affecte ou fichier supplementaire'); end if;
 select nvl(sum(bytes),0) into n from dba_free_space where tablespace_name='TS_PROJET_ORACLE';
 if n<512*1024*1024 then raise_application_error(-20106,'Moins de 512 Mio deja libres dans TS_PROJET_ORACLE'); end if;
end;
/
create profile PROFIL_APPLI limit failed_login_attempts 5 password_lock_time 1/24
 password_life_time 90 password_grace_time 7 password_verify_function ORA12C_VERIFY_FUNCTION;
create user APP_OWNER no authentication default tablespace TS_PROJET_ORACLE temporary tablespace TEMP quota 512M on TS_PROJET_ORACLE profile PROFIL_APPLI account lock;
create user APP_REPORTING no authentication default tablespace TS_PROJET_ORACLE temporary tablespace TEMP quota 0 on TS_PROJET_ORACLE profile PROFIL_APPLI account lock;
create user APP_OPERATEUR no authentication default tablespace TS_PROJET_ORACLE temporary tablespace TEMP quota 0 on TS_PROJET_ORACLE profile PROFIL_APPLI account lock;
grant create session,create table,create view,create procedure to APP_OWNER;
create role ROLE_REPORTING;
create role ROLE_OPERATEUR;
prompt Comptes verrouilles sans secret. Suivre PC1_SERVEUR.md.
exit success
