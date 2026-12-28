whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set define on verify off echo off linesize 240 pagesize 200 trimspool on serveroutput on size unlimited
begin
 if user <> 'APP_OWNER1' or sys_context('USERENV','CURRENT_SCHEMA')<>user
 or upper(sys_context('USERENV','DB_NAME'))<>'ORCL' then
 raise_application_error(-20001,'Session attendue APP_OWNER1 sur ORCL'); end if;
end;
/
column horodatage new_value stamp noprint
select to_char(systimestamp,'YYYYMMDD_HH24MISS_FF6') horodatage from dual;
