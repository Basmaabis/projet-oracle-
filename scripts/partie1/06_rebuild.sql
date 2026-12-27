@@00_garde_app.sql
-- Déclenchement explicite par DEFINE REBUILD_CONFIRM=COMMERCE_SYNTHETIC_V1.
SET DEFINE ON
DECLARE
  n NUMBER;
BEGIN
  IF '&&REBUILD_CONFIRM' <> 'COMMERCE_SYNTHETIC_V1' THEN
    RAISE_APPLICATION_ERROR(-20011,'Confirmation REBUILD absente'); END IF;
  SELECT COUNT(*) INTO n FROM commerce_project_marker
    WHERE id=1 AND signature='COMMERCE_SYNTHETIC_V1';
  IF n<>1 THEN RAISE_APPLICATION_ERROR(-20012,'Marqueur projet absent'); END IF;
  SELECT COUNT(*) INTO n FROM user_tables WHERE table_name NOT IN
    ('COMMERCE_PROJECT_MARKER','CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE');
  IF n<>0 THEN RAISE_APPLICATION_ERROR(-20013,'Tables étrangères au projet'); END IF;
  DELETE FROM lignes_commande;
  DELETE FROM commandes;
  DELETE FROM produits;
  DELETE FROM clients;
  DELETE FROM categories;
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('REBUILD : données synthétiques du schéma dédié effacées.');
END;
/
UNDEFINE REBUILD_CONFIRM
