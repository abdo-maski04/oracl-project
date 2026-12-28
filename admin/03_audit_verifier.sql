-- Controle de l'etat initial OFF. Aucun changement de configuration ou de trace.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off linesize 240 pagesize 100 define on verify off serveroutput on
column horodatage new_value stamp noprint
column policy_name format a27
column object_schema format a15
column object_name format a25
column audit_option format a16
column entity_name format a25
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/04_securite/audit_&stamp..lst create
select user,sys_context('USERENV','DB_NAME') base,systimestamp instant from dual;
select policy_name,audit_option,object_schema,object_name,condition_eval_opt
from audit_unified_policies
where policy_name in ('ORA_LOGON_FAILURES','POL_ECHECS_CONNEXION','POL_SUPPRESSIONS_ECOM',
                      'POL_PRODUITS_UPDATE','POL_INSERT_LIGNES_ECOM')
order by policy_name,object_name;
select policy_name,enabled_option,entity_type,entity_name,success,failure
from audit_unified_enabled_policies
where policy_name in ('ORA_LOGON_FAILURES','POL_ECHECS_CONNEXION','POL_SUPPRESSIONS_ECOM',
                      'POL_PRODUITS_UPDATE','POL_INSERT_LIGNES_ECOM')
order by policy_name,entity_name;

declare
  n number;
begin
  select count(*) into n from v$database where name='ORCL' and cdb='NO';
  if n<>1 then raise_application_error(-20210,'Verification reservee a ORCL non-CDB'); end if;

  select count(*) into n from audit_unified_policies
   where policy_name='ORA_LOGON_FAILURES' and audit_option='LOGON';
  if n<>1 then raise_application_error(-20211,'Action LOGON attendue dans ORA_LOGON_FAILURES'); end if;

  -- Une seule occurrence de chaque action, sans filtre et sans action supplementaire.
  select count(*) into n from (
    select policy_name from audit_unified_policies
    where policy_name in ('POL_SUPPRESSIONS_ECOM','POL_PRODUITS_UPDATE',
                          'POL_INSERT_LIGNES_ECOM')
    group by policy_name
    having count(*) = case when policy_name='POL_SUPPRESSIONS_ECOM' then 2 else 1 end
       and count(distinct case when object_schema='APP_OWNER1' and object_type='TABLE'
            and condition_eval_opt='NONE' and audit_only_toplevel='NO'
            and ((policy_name='POL_SUPPRESSIONS_ECOM' and audit_option='DELETE'
                  and object_name in ('COMMANDES','LIGNES_COMMANDE'))
              or (policy_name='POL_PRODUITS_UPDATE' and audit_option='UPDATE' and object_name='PRODUITS')
              or (policy_name='POL_INSERT_LIGNES_ECOM' and audit_option='INSERT' and object_name='LIGNES_COMMANDE'))
            then object_name end)=count(*)
  );
  if n<>3 then raise_application_error(-20212,'Verifier definitions, objets, actions et filtres des trois politiques'); end if;

  select count(*) into n from audit_unified_policies where policy_name='POL_ECHECS_CONNEXION';
  if n<>0 then raise_application_error(-20213,'Politique LOGON redondante detectee'); end if;

  -- Trois activations exclusives. L'absence de ligne INSERT impose le mode OFF.
  select count(*) into n from audit_unified_enabled_policies
   where policy_name in ('ORA_LOGON_FAILURES','POL_SUPPRESSIONS_ECOM','POL_PRODUITS_UPDATE',
                         'POL_INSERT_LIGNES_ECOM','POL_ECHECS_CONNEXION');
  if n<>3 then raise_application_error(-20214,'Nombre d activations inattendu. INSERT doit etre OFF'); end if;

  select count(distinct policy_name) into n from audit_unified_enabled_policies
   where enabled_option='BY USER' and entity_type='USER' and entity_name='ALL USERS' and failure='YES'
     and ((policy_name='ORA_LOGON_FAILURES' and success='NO')
       or (policy_name in ('POL_SUPPRESSIONS_ECOM','POL_PRODUITS_UPDATE') and success='YES'));
  if n<>3 then raise_application_error(-20215,'Portee ALL USERS ou options SUCCESS/FAILURE incorrectes'); end if;
  dbms_output.put_line('AUDIT_POLICIES_OK');
end;
/
select event_timestamp,dbusername,action_name,object_schema,object_name,return_code
from unified_audit_trail
where dbusername in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING')
and (object_schema='APP_OWNER1' or (action_name='LOGON' and return_code<>0))
and event_timestamp>=systimestamp-interval '2' day
order by event_timestamp desc fetch first 100 rows only;
select username,account_status,profile,lock_date from dba_users where username in ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING');
select grantee,privilege from dba_tab_privs where owner='APP_OWNER1' and table_name='RECHERCHER_CLIENTS_VULN';
prompt FIN_VERIFICATION_AUDIT
spool off
exit success rollback
