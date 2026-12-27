## 4.2

Version lue dans FREEPDB1 : Oracle AI Database 26ai Free, 23.26.4.0.0.
La politique historique COM_INC_INSERT audite les INSERT sur COMMERCE_INCIDENT.LIGNES_COMMANDE, succès et échecs.
L'essai A historique (une instruction INSERT SELECT, 10 000 lignes, ROLLBACK) produit une trace ; AUDSYS alloué reste à 43 712 512 octets avant et après. Sa durée comparable n'est pas disponible.
L'essai B historique (10 000 instructions, ROLLBACK) donne 2 à 10 002 traces, AUDSYS 43 712 512 à 53 084 160 octets et 3,980270 s. Preuve : results/audit/insert_individuel/rapport.md et journaux associés.
Ces allocations AUDSYS sont globales et ne donnent pas la taille propre des événements ; le ROLLBACK ne retire pas les traces.

## 4.3

V_RPT_COMMANDES : ID_COMMANDE, ID_CLIENT, DATE_COMMANDE, STATUT.
V_RPT_LIGNES : ID_COMMANDE, DATE_COMMANDE, STATUT, ID_CATEGORIE, ID_PRODUIT, QUANTITE, PRIX_UNITAIRE.
Aucun nom, e-mail, téléphone ou adresse dans ces colonnes. results/logs/test_acces_full.log:1067 montre ORA-00942 pour CLIENTS.
TDE chiffre les données au repos dans les fichiers et sauvegardes concernés.
TDE ne remplace ni le contrôle d'accès ni le chiffrement des connexions.
Data Redaction masque des valeurs retournées selon les politiques et le contexte.
Data Redaction ne supprime pas les données sous-jacentes ni leurs droits d'accès.
Ces deux fonctions ne sont pas activées par ce projet.
Vérifier les conditions de licence de l'édition déployée avant toute activation ; aucune disponibilité gratuite n'est présumée ici.

## 4.4

Les deux procédures RECHERCHER_CLIENTS existent et sont VALID dans COMMERCE_APP et COMMERCE_TEST ; seul ROLE_OPERATEUR détient EXECUTE sur la procédure COMMERCE_APP.
AUTHID DEFINER permet au rôle d'exécuter la procédure sécurisée avec les seuls droits EXECUTE.
Le SQL lié à :nom empêche le paramètre de modifier la structure de la requête.
CURRENT_USER ferait dépendre les accès aux tables des droits du compte appelant et n'est pas retenu ici.
La procédure vulnérable reste dans COMMERCE_TEST ; aucun droit EXECUTE applicatif n'a été observé.
Le test opérateur est préparé dans scripts/partie4/test_operateur_44.sql mais n'a pas été réexécuté dans cette tâche.
