-- Admin PDB (DBA_ vues). Ne pas supposer que cette requete est autorisee.
SET LINESIZE 180
PROMPT === Privil. sur roles de projet ===
SELECT grantee,owner,table_name,privilege
FROM dba_tab_privs WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING')
ORDER BY grantee,table_name,privilege;
PROMPT === Privil. SYSTEME des roles ===
SELECT * FROM dba_sys_privs WHERE grantee IN ('ROLE_OPERATEUR','ROLE_REPORTING');
PROMPT === Grants a PUBLIC sur objets de notre schema ===
SELECT grantee,owner,table_name,privilege FROM dba_tab_privs
WHERE owner='APP_OWNER1' AND grantee='PUBLIC';
PROMPT === Comptes OUVERTS (ne pas tenter de modifier les comptes systeme) ===
SELECT username,account_status,profile FROM dba_users
WHERE username IN ('APP_OWNER1','APP_OPERATEUR','APP_REPORTING');
