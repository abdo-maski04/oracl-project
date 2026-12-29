-- Fonctionne apres connexion avec un compte Oracle valide, uniquement en lecture.
SET LINESIZE 180
SET PAGESIZE 100
SPOOL preuves/00_reseau/test_connexion_session.log
PROMPT === TEST SESSION ORACLE ===
SELECT USER AS compte,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
       SYS_CONTEXT('USERENV','SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV','DB_NAME') AS database_name
FROM dual;
SELECT SYSDATE AS heure_serveur FROM dual;
SPOOL OFF
PROMPT Conserver preuves/00_reseau/test_connexion_session.log
