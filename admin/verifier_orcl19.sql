-- Lecture seule, SQL*Plus depuis la racine. Ne jamais saisir de secret ici.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off verify off define on linesize 240 pagesize 100 trimspool on
column horodatage new_value stamp noprint
column file_name format a75
column username format a22
column grantee format a22
column profile format a20
column owner format a15
column object_name format a30
column table_name format a35
column granted_role format a30
column privilege format a30
column resource_name format a35
column limit format a35
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/02_administration/orcl19_&stamp..lst create
select sysdate,name,cdb,open_mode,database_role from v$database;
select privilege from session_privs where privilege in
 ('CREATE TABLESPACE','CREATE USER','ALTER USER','CREATE PROFILE','CREATE ROLE','GRANT ANY PRIVILEGE','GRANT ANY OBJECT PRIVILEGE');
select owner,object_name,status from dba_objects where owner='SYS' and object_type='FUNCTION' and object_name='ORA12C_VERIFY_FUNCTION';
select tablespace_name,status,contents from dba_tablespaces where tablespace_name in ('USERS','TS_PROJET_ORACLE','TEMP');
select tablespace_name,file_name,bytes/1048576 taille_mio,autoextensible from dba_data_files where tablespace_name in ('USERS','TS_PROJET_ORACLE');
select tablespace_name,round(sum(bytes)/1048576,2) libre_mio from dba_free_space where tablespace_name in ('USERS','TS_PROJET_ORACLE') group by tablespace_name;
select tablespace_name,round(free_space/1048576,2) temp_libre_mio from dba_temp_free_space;
select username,account_status,authentication_type,default_tablespace,temporary_tablespace,profile from dba_users where username in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','APP_RESTORE');
select role from dba_roles where role in ('ROLE_REPORTING','ROLE_OPERATEUR');
select resource_name,limit from dba_profiles where profile='PROFIL_APPLI' and resource_type='PASSWORD';
select username,tablespace_name,bytes/1048576 utilise_mio,max_bytes/1048576 quota_mio from dba_ts_quotas where username in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING');
select grantee,privilege from dba_sys_privs where grantee in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING');
select grantee,granted_role from dba_role_privs where grantee in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING');
select grantee,table_name,privilege from dba_tab_privs where owner='APP_OWNER1' and grantee in ('PUBLIC','ROLE_REPORTING','APP_REPORTING','ROLE_OPERATEUR');
select owner,tablespace_name,segment_type,round(sum(bytes)/1048576,2) mio from dba_segments where owner='APP_OWNER1' or tablespace_name='TS_PROJET_ORACLE' group by owner,tablespace_name,segment_type;
select username,profile from dba_users where username='APP_OWNER1';
select grantee,granted_role from dba_role_privs start with grantee in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','PUBLIC') connect by nocycle prior granted_role=grantee;
select grantee,table_name,column_name,privilege from dba_col_privs where owner='APP_OWNER1';
select tablespace_name,round(sum(bytes)/1048576,2) libre_mio from dba_free_space where tablespace_name='TS_PROJET_ORACLE' group by tablespace_name;
prompt FIN_CONTROLES_ORCL19
spool off
exit success rollback
