-- AUDIT_VIEWER / DBA; relever 2 horodatages reeles par essais.
SET LINESIZE 200
SELECT audit_type, action_name, object_name, count(*) as nombre_traces
FROM unified_audit_trail
WHERE dbusername='APP_OWNER1' AND object_name='LIGNES_COMMANDE'
AND action_name='INSERT' AND event_timestamp>SYSTIMESTAMP-INTERVAL '1' DAY
GROUP BY audit_type,action_name,object_name;
-- Comparez les nombres OFF/ON dans des fenetres de temps separees.
-- La politique peut enregistrer une entree par instruction, pas par ligne.
