CREATE OR REPLACE PROCEDURE commerce_test.rechercher_clients(p_nom IN VARCHAR2, p_resultat OUT SYS_REFCURSOR)
AUTHID DEFINER
AS
BEGIN
  OPEN p_resultat FOR 'SELECT id_client, nom FROM commerce_test.clients WHERE nom = ''' || p_nom || '''';
END;
/

