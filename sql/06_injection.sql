-- Uniquement la procedure liee dans le schema actif.
CREATE OR REPLACE PROCEDURE rechercher_clients (
    p_nom IN VARCHAR2, p_result OUT SYS_REFCURSOR
) AUTHID DEFINER AS
BEGIN
    OPEN p_result FOR
      'SELECT id_client,nom FROM clients WHERE nom = :nom' USING p_nom;
END;
/
