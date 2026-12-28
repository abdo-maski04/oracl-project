-- Migration distincte apres revue DBA et controle des dependances uniquement.
@@sql/garde_projet.sql
spool preuves/04_securite/objets_&stamp..lst create
@@sql/05_reporting.sql
@@sql/06_injection.sql
select object_name,status from user_objects where object_type in ('VIEW','PROCEDURE');
select name,line,position,text from user_errors order by name,sequence;
spool off
exit success rollback
