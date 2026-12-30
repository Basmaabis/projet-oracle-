CREATE OR REPLACE PROCEDURE rechercher_clients(p_nom IN VARCHAR2, p_resultat OUT SYS_REFCURSOR)
AUTHID DEFINER
AS
BEGIN
  OPEN p_resultat FOR 'SELECT id_client, nom FROM clients WHERE nom = :nom' USING p_nom;
END;
/

