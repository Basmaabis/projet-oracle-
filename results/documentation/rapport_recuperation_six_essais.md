Les six essais alternes sont termines avec un schema COMMERCE_INCIDENT entierement valide, droits presents et R2 execute par APP_REPORTING. Chaque essai valide 20000 clients, 30 categories, 5000 produits, 200000 commandes et 899211 lignes, 34 contraintes ENABLED VALIDATED, zero orphelin, et les 24 totaux mensuels identiques a la reference.

La preparation a utilise le reoctroi des droits objet autorise, a la place d'un nouvel import initial. Le diagnostic a confirme des definitions de vues locales sans COMMERCE_APP explicite. La recompilation initiale et les GRANT objet dans la copie ont reussi. Aucun nouveau privilege systeme n'a ete accorde.

Les durees sont calculees avec une horloge monotone. Les bornes UTC sont conservees dans timings.json, y compris pour chaque phase. Le total mesure depuis la preparation des FK jusqu'a la validation complete, droits compris, inclut les lectures du catalogue entre phases et les frais d'orchestration. Les delais de lancement et d'authentification SQL*Plus sont inclus. Une phase activation a 0 dans REPLACE signifie qu'elle est incluse dans impdp, qui recree les FK. Les valeurs par phase ne doivent donc pas etre additionnees sans tenir compte de ce perimetre.

| Variante | Phase | N | Mediane secondes | Min | Max |
|---|---|---:|---:|---:|---:|
| replace | fk_preparation | 3 | 0.456 | 0.430 | 1.734 |
| replace | import | 3 | 63.295 | 58.892 | 69.411 |
| replace | fk_activation | 3 | 0.000 | 0.000 | 0.000 |
| replace | compilation | 3 | 0.437 | 0.317 | 0.538 |
| replace | object_grants | 3 | 0.423 | 0.406 | 0.474 |
| replace | validation | 3 | 4.541 | 2.802 | 4.557 |
| replace | total | 3 | 74.877 | 65.241 | 78.435 |
| truncate | fk_preparation | 3 | 0.391 | 0.320 | 1.168 |
| truncate | import | 3 | 40.435 | 39.276 | 46.647 |
| truncate | fk_activation | 3 | 1.482 | 1.223 | 2.347 |
| truncate | compilation | 3 | 0.340 | 0.260 | 0.393 |
| truncate | object_grants | 3 | 0.396 | 0.304 | 0.477 |
| truncate | validation | 3 | 3.144 | 2.635 | 4.758 |
| truncate | total | 3 | 47.896 | 47.222 | 58.362 |

Ordre des essais REPLACE, TRUNCATE, REPLACE, TRUNCATE, REPLACE, TRUNCATE. Un lot identique de 300 commandes, chacune avec 3 produits distincts, soit 900 lignes, est insere et valide avant chaque incident. Les IDs vont de 910000001 a 910000300 inclus. La suppression porte sur juillet 2025 et est validee par COMMIT.

Le point T0 utilise le dump coherent preexistant incident_t0_20261219_183004.dmp au SCN 2467516. T0 UTC = 2026-12-19 18:33:23.205983. Il ne s’agit pas d’une sauvegarde recente refaite pour chaque essai. La fenetre RPO T1-T0 comprend donc l’age de cette sauvegarde et augmente entre essais. Chaque T1 est enregistre apres COMMIT des ajouts et avant suppression. Le RPO en volume est exactement 300 commandes et 900 lignes par essai, avec leur liste exhaustive dans commandes_perdues.csv.

| Essai | Variante | T1 UTC | Fenetre RPO secondes | RTO complet secondes |
|---|---|---|---:|---:|
| 1 | replace | 2026-12-20 14:09:33.330417 | 70570.124 | 78.435 |
| 2 | truncate | 2026-12-20 14:10:54.627913 | 70651.422 | 58.362 |
| 3 | replace | 2026-12-20 14:11:55.721443 | 70712.515 | 74.877 |
| 4 | truncate | 2026-12-20 14:13:13.310520 | 70790.105 | 47.896 |
| 5 | replace | 2026-12-20 14:14:03.684259 | 70840.478 | 65.241 |
| 6 | truncate | 2026-12-20 14:15:11.816223 | 70908.610 | 47.222 |

Transitions observees dans DBA_OBJECTS et droits releves apres chaque phase. Les nombres de mentions ROLE ci-dessous permettent de reperer les pertes, les details DBA_TAB_PRIVS/DBA_COL_PRIVS figurant dans chaque journal.

- 01_replace_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 01_replace_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 01_replace_after_import.log: vues [('V_RPT_COMMANDES', 'INVALID'), ('V_RPT_LIGNES', 'INVALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 01_replace_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 01_replace_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 01_replace_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_fk_activation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_import.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 02_truncate_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 03_replace_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 03_replace_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 03_replace_after_import.log: vues [('V_RPT_COMMANDES', 'INVALID'), ('V_RPT_LIGNES', 'INVALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 03_replace_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 03_replace_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 03_replace_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_fk_activation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_import.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 04_truncate_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 05_replace_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 05_replace_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 05_replace_after_import.log: vues [('V_RPT_COMMANDES', 'INVALID'), ('V_RPT_LIGNES', 'INVALID')], mentions ROLE_OPERATEUR=0, ROLE_REPORTING=2.
- 05_replace_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 05_replace_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 05_replace_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_compilation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_fk_activation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_fk_preparation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_import.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_incident.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_object_grants.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.
- 06_truncate_after_validation.log: vues [('V_RPT_COMMANDES', 'VALID'), ('V_RPT_LIGNES', 'VALID')], mentions ROLE_OPERATEUR=7, ROLE_REPORTING=2.

REPLACE peut invalider les vues et supprime les droits objet des tables remplacees quand le dump T0 ne contient pas ces droits. Le reoctroi dans la copie fait partie du RTO mesure. Les droits sur les vues non remplacees sont distingues dans les journaux. TRUNCATE DATA_ONLY conserve les objets et droits; il requiert ici la desactivation puis ENABLE VALIDATE des FK. La compilation est mesuree dans les deux variantes pour assurer un point final comparable.

Aucune suppression du schema n’a ete effectuee. COMMERCE_APP, COMMERCE_TEST et COMMERCE_RESTORE_CHECK n’ont pas ete modifies. Aucun push ni redemarrage n’a ete execute. Les anciennes mesures restent conservees et sont historiques.
