whenever sqlerror exit failure rollback
set linesize 220 pagesize 100 define on verify off
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/04_securite/audit_&stamp..lst create
select policy_name,entity_name,success,failure from audit_unified_enabled_policies
where policy_name in ('POL_ECHECS_CONNEXION','POL_PRODUITS_UPDATE','POL_SUPPRESSIONS_ECOM','POL_INSERT_LIGNES_ECOM');
select event_timestamp,dbusername,action_name,object_schema,object_name,return_code
from unified_audit_trail
where dbusername in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING')
and (object_schema='APP_OWNER1' or (action_name='LOGON' and return_code<>0))
and event_timestamp>=systimestamp-interval '2' day
order by event_timestamp desc fetch first 100 rows only;
select username,account_status,profile,lock_date from dba_users where username in ('APP_OPERATEUR','APP_REPORTING','APP_OWNER1');
select grantee,privilege from dba_tab_privs where owner='APP_OWNER1' and table_name='RECHERCHER_CLIENTS_VULN';
spool off
exit success rollback
