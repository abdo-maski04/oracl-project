-- Seulement dans le conteneur, via sqlplus -s / as sysdba
whenever sqlerror exit failure
set echo off verify off serveroutput on
begin
 if sys_context('USERENV','DB_NAME') <> 'FREE' then
   raise_application_error(-20001,'Base inattendue');
 end if;
end;
/
alter session set container=FREEPDB1;
select name,open_mode from v$pdbs;
select version_full from v$instance;
select tablespace_name,status from dba_tablespaces;
select value from v$parameter where name='db_create_file_dest';
select count(*) as roles_existants from dba_roles;
select count(*) as politiques from audit_unified_policies;
select count(*) from unified_audit_trail where 1=0;
select object_name,status from dba_objects where owner='SYS' and object_type='PACKAGE'
 and object_name in ('DBMS_DATAPUMP','DBMS_STATS','DBMS_XPLAN');
select directory_name,directory_path from dba_directories where directory_name='DP_ECOM';
begin dbms_output.put_line('PL/SQL OK'); end;
/
exit success
