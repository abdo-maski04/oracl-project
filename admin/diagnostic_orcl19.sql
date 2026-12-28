-- Depuis la racine du projet, SQL*Plus local avec acces DBA en lecture.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off verify off linesize 260 pagesize 100 trimspool on tab off
column file_name format a100
column username format a32
column grantee format a30
column privilege format a32
column role format a32
column table_name format a32
column profile format a24
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/02_administration/lecture_&stamp..lst create
select sysdate, name,cdb,open_mode,log_mode from v$database;
select name from v$active_services;
prompt === Allocation et espace libre en MiB, hors TEMP ===
with f as (
 select tablespace_name,sum(bytes) alloc,
 sum(case autoextensible when 'YES' then greatest(bytes,maxbytes) else bytes end) plafond
 from dba_data_files group by tablespace_name
), l as (
 select tablespace_name,sum(bytes) libre,max(bytes) plus_grand
 from dba_free_space group by tablespace_name
)
select t.tablespace_name,t.status,t.contents,t.block_size,
 round(f.alloc/1048576,1) alloue,
 round((f.alloc-nvl(l.libre,0))/1048576,1) occupe,
 round(nvl(l.libre,0)/1048576,1) libre,
 round(nvl(l.plus_grand,0)/1048576,1) plus_grand,
 round(f.plafond/1048576,1) max_config,
 round(m.used_space*t.block_size/1048576,1) utilise_metrique,
 round(m.tablespace_size*t.block_size/1048576,1) capacite_metrique,
 round(m.used_percent,2) pct_metrique
from dba_tablespaces t left join f on f.tablespace_name=t.tablespace_name
left join l on l.tablespace_name=t.tablespace_name
left join dba_tablespace_usage_metrics m on m.tablespace_name=t.tablespace_name
order by 1;
select d.tablespace_name,d.file_name,d.autoextensible,round(d.bytes/1048576,1) mib,
 round(d.increment_by*t.block_size/1048576,2) pas_mib,
 round(case when d.autoextensible='YES' then greatest(d.maxbytes-d.bytes,0) else 0 end/1048576,1) extension_mib
from (select tablespace_name,file_name,autoextensible,bytes,increment_by,maxbytes from dba_data_files
 union all select tablespace_name,file_name,autoextensible,bytes,increment_by,maxbytes from dba_temp_files) d
join dba_tablespaces t on t.tablespace_name=d.tablespace_name order by 1,2;
select tablespace_name,round(free_space/1048576,1) temp_libre_mib from dba_temp_free_space;
select username,account_status,authentication_type,default_tablespace,temporary_tablespace,profile
from dba_users where oracle_maintained='N' or username in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','APP_RESTORE') order by 1;
select username,tablespace_name,bytes,max_bytes from dba_ts_quotas where username in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','APP_RESTORE');
select role from dba_roles where role in ('ROLE_REPORTING','ROLE_OPERATEUR','APP_OWNER1','APP_OPERATEUR','APP_REPORTING','APP_RESTORE');
select profile,resource_name,limit from dba_profiles where profile='PROFIL_APPLI';
select grantee,privilege,admin_option from dba_sys_privs where grantee in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING','PUBLIC');
select grantee,granted_role,default_role from dba_role_privs where grantee in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING');
select grantee,owner,table_name,privilege from dba_tab_privs
where (owner='APP_OWNER1' and grantee in ('APP_OPERATEUR','APP_REPORTING','ROLE_OPERATEUR','ROLE_REPORTING','PUBLIC'))
or (owner='SYS' and table_name in ('DBMS_STATS','DBMS_XPLAN','DBMS_OUTPUT','PLAN_TABLE$') and grantee in ('APP_OWNER1','PUBLIC'));
select grantee,table_name,column_name,privilege from dba_col_privs where owner='APP_OWNER1';
select owner,object_name,status from dba_objects where owner='SYS' and object_name in ('ORA12C_VERIFY_FUNCTION','DBMS_STATS','DBMS_XPLAN','PLAN_TABLE$');
select privilege from session_privs where privilege in ('CREATE USER','ALTER USER','CREATE ROLE','CREATE PROFILE','GRANT ANY PRIVILEGE','GRANT ANY OBJECT PRIVILEGE','GRANT ANY ROLE');
prompt FIN_DIAGNOSTIC_ORCL
spool off
exit success rollback
