prompt Archive de provisionnement. Execution bloquee sur le projet installe.
exit failure rollback
-- ORCL uniquement. Verifier le disque, le chemin et les droits Windows avant accord.
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
variable controles_ok number
execute :controles_ok := 0
@@preconditions_orcl19.sql
declare
 n number;
begin
 if nvl(:controles_ok,0)<>1 then raise_application_error(-20115,'Preconditions non validees'); end if;
 select count(*) into n from dba_tablespaces where tablespace_name='TS_PROJET_ORACLE';
 if n>0 then raise_application_error(-20110,'Tablespace existant, arret'); end if;
 select count(*) into n from session_privs where privilege='CREATE TABLESPACE';
 if n<>1 then raise_application_error(-20111,'CREATE TABLESPACE absent'); end if;
 select count(*) into n from dba_data_files where tablespace_name='USERS'
 and upper(file_name)='C:\APP\ORACLE\ORADATA\ORCL\USERS01.DBF';
 if n<>1 then raise_application_error(-20112,'Chemin ORCL a revalider'); end if;
end;
/
create smallfile tablespace TS_PROJET_ORACLE
 datafile 'C:\APP\ORACLE\ORADATA\ORCL\TS_PROJET_ORACLE01.DBF'
 size 576M autoextend off
 extent management local autoallocate
 segment space management auto;
exit success
