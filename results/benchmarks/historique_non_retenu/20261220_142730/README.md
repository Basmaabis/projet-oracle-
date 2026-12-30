# HISTORIQUE — NON RETENU pour les requêtes R1/R2/R3 du sujet

Ces benchmarks agrègent par statut et l'ancien R3 renvoie 20 produits. Ils ne sont pas les mesures des requêtes conformes au sujet. Fichiers et index historiques conservés.

# Expérience d'optimisation Oracle

## Protocole

Les statistiques de COMMERCE_APP sont collectées avant les essais.
R1 agrège les commandes et montants par statut pour un client sur 12 mois.
R1_G utilise le client 1, R1_T le client 15000. R2 agrège par statut sur
juillet 2024 ou sur 2024. R3 classe les 20 produits par quantité sur
juillet à septembre 2024. Les commandes annulées sont exclues.
Les dates et l'identifiant client sont liés par DBMS_SQL, avec borne haute exclue.

BASE utilise la requête initiale. INDEX ajoute un seul index expérimental.
REWRITE conserve l'index et réécrit l'agrégation par commande pour R1/R2.
TRADE ajoute le hint FULL(l) à la requête initiale R3 avec index.
Les doubles MINUS ont renvoyé zéro différence. Chaque série comporte une
chauffe et cinq mesures. Les médianes utilisent les différences des compteurs
V$SQL du curseur, observés dans une session administrative séparée.
Les millisecondes sont le temps écoulé du curseur, pas la durée du lancement
Docker. Rows compte les lignes retournées, pas toutes les lignes parcourues.
Les plans ALLSTATS LAST affichent les lignes réellement parcourues.

## Choix et limites

Le premier index sur produit et colonnes de couverture a été retiré.
Le second, IX_EXP_LIGNES_COUV2, est conservé pour les recherches sélectives
de R1. id_commande est la clé de jointure par égalité. quantite et
prix_unitaire couvrent le calcul du montant. La plage de dates appartient à
COMMANDES et utilise son index existant sur client et date. L'index ajouté
ne fournit pas le tri agrégé de R3. Pour R1_T, les lectures ont baissé de
20 à 14. Les gros volumes ne présentent pas de gain systématique.

L'index occupe 16 777 216 octets. Les insertions de 10 000 lignes, annulées
après chaque essai, ont une médiane de 2 centièmes de seconde avec et sans
index. Cette résolution ne permet pas de conclure à un coût nul.
Le hint FULL(l) n'a pas changé le plan de R3 dans cet essai.
Les mesures dépendent du cache, du matériel et de la charge concurrente.
L'index reste en place à la fin de l'expérience.

## Reproduction

06_optimisation.sql reçoit EXP_ACTION, EXP_SCENARIO, EXP_PHASE et EXP_RUN
comme variables SQL*Plus. lancer_experience.ps1 orchestre les essais et
demande le mot de passe à l'exécution. Il exige que l'index expérimental
ne préexiste pas. L'essai crée et retire cet index, puis laisse les données
de test annulées. Les journaux du second candidat sont dans logs/candidat2.
Le premier candidat est conservé dans 06_candidat1.sql et les journaux racine.

