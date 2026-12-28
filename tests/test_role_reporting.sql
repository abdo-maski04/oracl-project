whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
set serveroutput on verify off define on
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
spool preuves/04_securite/reporting_&stamp..lst create
declare
 n number;
begin
 if user<>'APP_REPORTING' or upper(sys_context('USERENV','DB_NAME'))<>'ORCL' then raise_application_error(-20041,'Mauvaise session'); end if;
 select count(*) into n from session_roles where role='ROLE_REPORTING';
 if n<>1 then raise_application_error(-20042,'Role absent'); end if;
end;
/
select * from session_roles;
select privilege from session_privs;
select count(*) from APP_OWNER1.V_REPORT_COMMANDES;
select count(*) from APP_OWNER1.V_REPORT_CLIENTS_ANONYMES;
declare
 n number;
begin
 begin
  execute immediate 'select count(*) from APP_OWNER1.CLIENTS where 1=0' into n;
  raise_application_error(-20043,'Lecture CLIENTS non attendue');
 exception when others then
  if sqlcode not in (-942,-1031) then raise; end if;
  dbms_output.put_line('Refus lecture '||sqlcode);
 end;
 begin
  execute immediate 'update APP_OWNER1.COMMANDES set statut=statut where 1=0';
  raise_application_error(-20044,'Droit UPDATE excessif');
 exception when others then
  if sqlcode not in (-942,-1031) then raise; end if;
  dbms_output.put_line('Refus UPDATE '||sqlcode);
 end;
end;
/
rollback;
prompt FIN_TEST_ROLE
spool off
exit success rollback
