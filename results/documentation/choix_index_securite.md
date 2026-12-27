# Décisions sur les index et la sécurité

## Index

La décision documentaire conserve le composite IX_AB_CMD_CLIENT_DATE(ID_CLIENT, DATE_COMMANDE, ID_COMMANDE), mesuré à 8 Mo, et IX_COMMANDES_CLIENT. Elle ne déclenche aucun DDL. Le composite sert l'égalité client, la plage de date et le tri déterministe de R1. E3 apporte un gain mesuré pour le gros client, pas universel. L'index simple est candidat à la redondance, mais son inutilité pour les autres accès n'a pas été démontrée. Les FK produits et catégories sont soutenues par leurs index. La PK des lignes couvre déjà ID_COMMANDE.

Le candidat date/statut E4 n'est pas retenu. Les comparaisons A/B de R2/R3 sont non concluantes, sans régression temporelle reproduite. Le coût mesuré du composite comprend 8 Mo de segment et davantage de redo et de lectures lors du lot fixe. Les intervalles d'insertion se chevauchent. Voir [mesures détaillées](../benchmarks/ab_cout_rapport.md).

## Données personnelles

CLIENTS.NOM et PRENOM identifient directement une personne, EMAIL est identifiant et donnée de contact. ID_CLIENT est une clé pseudonyme, pas une garantie d'anonymat. DATE_INSCRIPTION et PROFIL sont des attributs comportementaux qui restent des données personnelles quand ils sont rattachables à un client. Le schéma observé ne possède ni téléphone ni adresse. Les vues exposent des identifiants, dates, statuts et agrégats commerciaux, sans noms, prénoms ni e-mails. Le refus direct de CLIENTS est prouvé par ORA-00942.

## TDE et Data Redaction

TDE chiffre les données au repos et requiert une gestion sécurisée des clés. Il ne remplace pas les droits d'accès SQL. Data Redaction masque des valeurs rendues aux applications selon des politiques, sans modifier les valeurs stockées. Aucun des deux n'a été activé dans ce projet.

La matrice officielle Oracle 26ai indique Y pour TDE colonnes, TDE tablespaces et Redaction dans Free. Elle précise que le chiffrement, rechiffrement ou déchiffrement en ligne d'un tablespace existant n'est pas pris en charge en Free. En EE/EE-ES, ces fonctions requièrent l'option Advanced Security, payante. Le prétexte général « indisponible faute de licence en Free » serait donc incorrect pour cette version. La disponibilité technique d'une méthode précise n'a pas été testée.

Source consultée le 21 décembre 2026, [Oracle Database Licensing Information, table Security](https://docs.oracle.com/en/database/oracle/oracle-database/26/dblic/Licensing-Information.html).

## AUTHID et variables de liaison

AUTHID DEFINER utilise les droits du propriétaire de la procédure et permet d'exposer une opération limitée au rôle par EXECUTE. CURRENT_USER utilise les droits de l'appelant, qui doit disposer des accès nécessaires. La version sûre lie p_nom avec USING et renvoie un SYS_REFCURSOR. La version vulnérable est confinée à COMMERCE_TEST sans octroi aux comptes applicatifs. Le verrouillage du propriétaire ne supprime pas ses objets ni les droits EXECUTE accordés.

La démonstration renvoie une ligne pour Nom12997 dans chaque version. Le paramètre injecté renvoie 20 000 lignes dans la version vulnérable et zéro dans la version sûre. APP_OPERATEUR appelle réellement la sûre et reçoit ORA-06550/PLS-00201 pour l'autre. Voir [preuves de démonstration](../audit/demo.log) et [connexion opérateur](../audit/test_app_operateur.log).
