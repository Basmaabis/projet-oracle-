# Titres des captures retenues

Titres proposés pour les légendes du rapport. Les images originales sont conservées sans ajout graphique.

| Fichier | Titre court |
|---|---|
| [01_volumes_contraintes.png](01_volumes_contraintes.png) | Volumes métier et 34 contraintes validées |
| [02_comptes_pdb.png](02_comptes_pdb.png) | État des comptes — avec erreur SPOOL de diagnostic |
| [03_complexite_mot_de_passe_redigee.png](03_complexite_mot_de_passe_redigee.png) | Complexité des mots de passe et état du wallet |
| [05_parametres_profil.png](05_parametres_profil.png) | Paramètres du profil applicatif |
| [13_audit_echecs_connexion.png](13_audit_echecs_connexion.png) | Historique des échecs de connexion et du verrouillage |
| [17_droits_objet_roles_suite.png](17_droits_objet_roles_suite.png) | Droits objet des rôles applicatifs |
| [18_droits_colonnes_systeme.png](18_droits_colonnes_systeme.png) | Droits par colonne et privilèges système |
| [23_audit_textes_insert.png](23_audit_textes_insert.png) | Textes SQL des insertions auditées |
| [25_procedures_valides_droits.png](25_procedures_valides_droits.png) | Validité des procédures et droit EXECUTE |
| [27_operateur_lecture_refus_prix.png](27_operateur_lecture_refus_prix.png) | Opérateur : lecture autorisée et modification du prix refusée |
| [28_operateur_procedure_securisee.png](28_operateur_procedure_securisee.png) | Appel autorisé de la procédure sécurisée |
| [29_reporting_vue_et_refus_clients.png](29_reporting_vue_et_refus_clients.png) | Reporting : lecture de la vue et refus sur CLIENTS |
| [30_R1_mesure_88_gets.png](30_R1_mesure_88_gets.png) | R1 optimisée : résultat et mesure individuelle à 88 gets |
| [31_R1_mesure_1894_gets.png](31_R1_mesure_1894_gets.png) | R1 de référence : résultat et mesure individuelle à 1 894 gets |
| [32_recuperation_extrait_commandes_perdues.png](32_recuperation_extrait_commandes_perdues.png) | Extrait des identifiants perdus après restauration |
| [33_recuperation_durees_phases.png](33_recuperation_durees_phases.png) | Durées mesurées des phases de récupération |
| [34_verrouillage_et_deverrouillage.png](34_verrouillage_et_deverrouillage.png) | Verrouillage après cinq échecs puis déverrouillage |
| [35_injection_resultats_partiels.png](35_injection_resultats_partiels.png) | Démonstration des procédures — résultats partiels |
| [36_injection_comparaison_et_erreurs_terminal.png](36_injection_comparaison_et_erreurs_terminal.png) | Comparaison des recherches : 1/1 normalement, 0/20 000 avec injection |
| [37_R1_plan_baseline.png](37_R1_plan_baseline.png) | Plan R1 avant optimisation : 1 894 buffers |
| [38_R1_plan_E3.png](38_R1_plan_E3.png) | Plan R1 après E3 : 88 buffers |
| [39_recuperation_volumes_importes.png](39_recuperation_volumes_importes.png) | Data Pump : volumes importés dans le schéma incident |
| [40_recuperation_horodatages_partiels.png](40_recuperation_horodatages_partiels.png) | Horodatages des six restaurations — affichage tronqué |

Remarques : la capture 02 comporte une erreur SPOOL ; la 36 contient des erreurs de terminal en bas. La 39 prouve les volumes importés, pas tous les contrôles post-restauration. La 40 tronque notamment les colonnes RPO et volumes perdus : elle ne permet pas de lire ces valeurs. Les captures 37 et 38 proviennent de plans historiques affichés depuis des fichiers.

Capture 41 — Verrouillage APP_REPORTING, traces d’audit et état final des comptes. DELETE WHERE 1=0 : preuve d’audit de l’instruction uniquement, aucune suppression réelle démontrée.

- [42_recuperation_six_essais_RTO_RPO.png](42_recuperation_six_essais_RTO_RPO.png) — Récupération : horodatages, RTO, fenêtre RPO et pertes des six essais

- [43_recuperation_validation_REPLACE.png](43_recuperation_validation_REPLACE.png) — Contrôles historiques après restauration REPLACE

- [44_recuperation_validation_TRUNCATE.png](44_recuperation_validation_TRUNCATE.png) — Contrôles historiques après restauration TRUNCATE
