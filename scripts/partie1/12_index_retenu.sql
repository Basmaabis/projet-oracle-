@@00_garde_app.sql
-- Reproduit la configuration retenue, uniquement après chargement vide.
DECLARE
  n NUMBER;
  v_colonnes VARCHAR2(4000);
BEGIN
  SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_AB_CMD_CLIENT_DATE';
  IF n=0 THEN
    EXECUTE IMMEDIATE 'CREATE INDEX ix_ab_cmd_client_date ON commandes(id_client,date_commande,id_commande)';
  ELSE
    SELECT LISTAGG(column_name,',') WITHIN GROUP (ORDER BY column_position)
      INTO v_colonnes FROM user_ind_columns WHERE index_name='IX_AB_CMD_CLIENT_DATE';
    IF v_colonnes<>'ID_CLIENT,DATE_COMMANDE,ID_COMMANDE' THEN
      RAISE_APPLICATION_ERROR(-20012,'Index existant de definition differente');
    END IF;
  END IF;
END;
/
