-- Collecte seulement, session neuve avec droits de lecture deja attribues.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set define on verify off echo off linesize 240 pagesize 200 trimspool on
begin
 if upper(sys_context('USERENV','DB_NAME'))<>'ORCL' then
 raise_application_error(-20031,'ORCL attendu'); end if;
end;
/
set transaction read only;
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/04_securite/prerequis_audit_&stamp..log create
select user compte,sys_context('USERENV','DB_NAME') base,
 sessiontimezone fuseau_session,systimestamp instant from dual;
select role from session_roles where role in ('AUDIT_ADMIN','AUDIT_VIEWER');
select privilege from session_privs where privilege in ('AUDIT SYSTEM','SELECT ANY DICTIONARY');
select parameter,value from v$option where parameter='Unified Auditing';
-- FALSE ne signifie pas absence d'audit : examiner aussi le mode mixte.
select policy_name,audit_option,object_schema,object_name,
 condition_eval_opt,audit_only_toplevel from audit_unified_policies
where policy_name in ('POL_INSERT_LIGNES_ECOM','POL_SUPPRESSIONS_ECOM',
 'POL_PRODUITS_UPDATE','ORA_LOGON_FAILURES') order by policy_name,audit_option,object_name;
select policy_name,enabled_option,entity_name,entity_type,success,failure
from audit_unified_enabled_policies order by policy_name,entity_name;
select owner,table_name,trigger_name,status from all_triggers
where table_owner='APP_OWNER1' and table_name in ('COMMANDES','LIGNES_COMMANDE');
select owner,index_name,table_name,status,visibility from all_indexes
where table_owner='APP_OWNER1' and table_name in ('COMMANDES','LIGNES_COMMANDE');
select count(*) traces_accessibles from unified_audit_trail
where dbusername='APP_OWNER1' and event_timestamp>systimestamp-interval '1' hour;
prompt COLLECTE UNIQUEMENT - aucune politique modifiee, aucun evenement provoque
rollback;
spool off
exit success rollback
