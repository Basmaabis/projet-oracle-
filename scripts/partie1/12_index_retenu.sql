@@00_garde_app.sql
-- Reproduit la configuration retenue, uniquement aprÃƒÂ¨s chargement vide.
DECLARE
  n NUMBER;
  v_colonnes VARCHAR2(4000);
  v_status VARCHAR2(8); v_table VARCHAR2(128);
BEGIN
  SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_AB_CMD_CLIENT_DATE';
  IF n=0 THEN
    EXECUTE IMMEDIATE 'CREATE INDEX ix_ab_cmd_client_date ON commandes(id_client,date_commande,id_commande)';
  ELSE
    SELECT status,table_name INTO v_status,v_table FROM user_indexes WHERE index_name='IX_AB_CMD_CLIENT_DATE';
    IF v_status<>'VALID' OR v_table<>'COMMANDES' THEN RAISE_APPLICATION_ERROR(-20012,'Index invalide ou table incorrecte'); END IF;
    SELECT COUNT(*) INTO n FROM user_indexes WHERE index_name='IX_AB_CMD_CLIENT_DATE' AND index_type='NORMAL' AND uniqueness='NONUNIQUE';
    IF n<>1 THEN RAISE_APPLICATION_ERROR(-20012,'Type ou unicite index non conforme'); END IF;
    SELECT COUNT(*) INTO n FROM user_ind_columns WHERE index_name='IX_AB_CMD_CLIENT_DATE' AND descend<>'ASC';
    IF n<>0 THEN RAISE_APPLICATION_ERROR(-20012,'Ordre des colonnes index non conforme'); END IF;
    SELECT LISTAGG(column_name,',') WITHIN GROUP (ORDER BY column_position)
      INTO v_colonnes FROM user_ind_columns WHERE index_name='IX_AB_CMD_CLIENT_DATE';
    IF v_colonnes<>'ID_CLIENT,DATE_COMMANDE,ID_COMMANDE' THEN
      RAISE_APPLICATION_ERROR(-20012,'Index existant de definition differente');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Index conforme : creation ignoree');
  END IF;
END;
/
