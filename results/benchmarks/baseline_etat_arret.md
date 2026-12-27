Baseline interrompue avant la premiere execution de requete.

Connexion SQL*Plus via docker exec -i oracle-free sqlplus -s /nolog, CONNECT transmis par stdin avec la variable utilisateur Windows COMMERCE_PASSWORD. SELECT USER a retourne COMMERCE_APP et le conteneur est FREEPDB1. Aucun secret n'est ecrit.

Les anciens fichiers ont ete copies sous results/benchmarks/historique_non_retenu dans un sous-dossier horodate. Les originaux sont conserves. Les trois index IX_COMMANDES_CLIENT(ID_CLIENT), IX_LIGNES_PRODUIT et IX_PRODUITS_CATEGORIE sont presents. Aucun composite experimental n'a ete trouve. La cle primaire composee PK_LIGNES_COMMANDE est un index de contrainte conserve.

Parametres fixes dans baseline_config.json: gros client 1 avec 894 commandes; client typique 13 avec 4 commandes globales et 1 dans la fenetre 2025-01-01 incluse / 2026-01-01 exclue. R1 et R2 annee couvrent 2025. R2 mois couvre juillet 2025. R3 couvre octobre a decembre 2025. Les preuves de selection et dates de statistiques sont dans baseline_parametres_stats.log. DBMS_STATS.GATHER_SCHEMA_STATS('COMMERCE_APP') a ete execute avec succes. Comptages statistiques 20000 clients, 30 categories, 5000 produits, 200000 commandes, 899211 lignes, 1 marqueur.

Le script de chauffe comporte une erreur introduite lors de sa preparation: SQL*Plus n'accepte pas VARIABLE DATE. Les binds DATE_DEBUT et DATE_FIN n'ont donc pas ete declares, entrainant SP2-0552. R1 n'a pas ete executee. WHENEVER SQLERROR ne detecte pas les erreurs de commandes SQL*Plus SP2, d'ou un code de retour processus nul malgre cet echec. L'appel DBMS_XPLAN.DISPLAY_CURSOR a ensuite retourne le message exact: User has no SELECT privilege on V$SESSION. Aucun plan n'a ete recupere.

Arret conforme a la consigne d'echec, sans correction/reexecution ni ajout de privilege. Aucun temps, buffer gets, A-Rows, E-Rows ou plan hash n'est mesure. Les cinq cas de baseline restent non mesures. Les requetes R2/R3 n'ont pas ete executees dans cette reprise. Aucune optimisation ni modification d'index ou de donnees n'a ete realisee. Aucun autre schema n'a ete modifie.
