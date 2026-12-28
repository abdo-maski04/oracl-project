select user,sys_context('USERENV','DB_NAME') base,sys_context('USERENV','SERVICE_NAME') service, systimestamp instant from dual;
