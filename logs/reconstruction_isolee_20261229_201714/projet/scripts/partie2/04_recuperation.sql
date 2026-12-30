-- Scenario principal : import initial et export T0 requis avant ce script.
-- Ne restaure pas a lui seul : impdp et validations restent des phases externes.
SET ECHO OFF VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
WHENEVER OSERROR EXIT FAILURE ROLLBACK
PROMPT Scenario principal COMMERCE_INCIDENT : 300 commandes, juillet 2025.
@@incident_scenario.sql
