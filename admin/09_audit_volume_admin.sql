-- Lecture seule : renseigner les bornes issues du log et la session du test.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set define on linesize 240 pagesize 200 verify off
accept debut char prompt 'Debut YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM : '
accept fin char prompt 'Fin YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM : '
accept session_test number prompt 'SESSIONID du log : '
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/04_securite/volume_audit_&stamp..log create
select policy_name,enabled_option,entity_name,success,failure
from audit_unified_enabled_policies order by policy_name;
SELECT audit_type, action_name, object_schema, object_name, return_code,
 unified_audit_policies, count(*) nombre_traces
FROM unified_audit_trail
WHERE dbusername='APP_OWNER1' AND object_schema='APP_OWNER1'
AND object_name='LIGNES_COMMANDE' AND action_name='INSERT'
AND sessionid=&session_test
AND event_timestamp >= to_timestamp_tz('&debut','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM')
AND event_timestamp <= to_timestamp_tz('&fin','YYYY-MM-DD HH24:MI:SS.FF6 TZH:TZM')
GROUP BY audit_type,action_name,object_schema,object_name,return_code,unified_audit_policies;
spool off
exit success rollback
