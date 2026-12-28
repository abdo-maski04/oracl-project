prompt Archive de provisionnement. Execution bloquee sur le projet installe.
exit failure rollback
-- INSTALLE UN SCHEMA APPLICATIF VIDE : NE PAS EXECUTER SUR UN SCHEMA EN PRODUCTION.
-- Lancer depuis le repertoire racine avec SQL*Plus ou SQLcl, connecte en APP_OWNER.
SET ECHO ON
SET TERMOUT ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE ON
SET TIMING ON
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SPOOL installation_application.log
@@sql/00_diagnostic.sql
@@sql/01_schema.sql
@@sql/02_chargement.sql
@@sql/04_verifications.sql
@@sql/03_requetes.sql
SPOOL OFF
PROMPT Installation application terminee. Verifier les resultats, pas seulement le code retour.
