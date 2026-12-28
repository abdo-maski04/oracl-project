-- Verification sans DDL. Dossier physique prive cote serveur a valider par le DBA.
select directory_name,directory_path from dba_directories where directory_name='DP_ECOM';
select grantee,privilege from dba_tab_privs where table_name='DP_ECOM' and type='DIRECTORY';
select username,default_tablespace from dba_users where username in ('APP_OWNER1','APP_RESTORE');
select tablespace_name,round(sum(bytes)/1048576,1) libre_mio from dba_free_space
where tablespace_name in ('TS_PROJET_ORACLE','TS_REPRISE') group by tablespace_name;
select systimestamp as heure_controle,current_scn from v$database;
