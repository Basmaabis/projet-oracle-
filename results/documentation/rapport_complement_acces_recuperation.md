Le complement des acces 2.2 est PASS. APP_OPERATEUR a insere une commande et sa ligne puis execute ROLLBACK. Les deux objets temporaires etaient absents apres annulation. Aucun privilege de sequence ou identite n'a ete necessaire. DBA_TAB_COLUMNS confirme 11 colonnes sur les deux vues, sans nom, email, telephone ou adresse. Le resume automatique du journal se trouve dans resume_automatique_test_acces.csv et son generateur dans tests/resume_test_acces.py.

La restauration des donnees Data Pump a reussi avec les deux variantes. La validation globale du schema reste FAIL parce que les deux vues de COMMERCE_INCIDENT sont INVALID. Le controle final a declenche l'arret, sans recompilation ni recreation.

Le dump source nouveau est backup/commerce_app_new_20261219_183004.dmp, conserve hors conteneur. SHA-256 : eeb608f8754922e8567a4f6465f007e0b8c273696a34b98ad1707667b45b32f8. Le dump T0 est aussi conserve hors conteneur sous backup/incident_t0_20261219_183004.dmp. Aucun dump existant n'a ete ecrase. L'import initial a utilise REMAP_SCHEMA et un tablespace dedie de 128 Mo, extensible par 32 Mo, plafonne a 512 Mo. Les droits objet ont ete exclus de l'import initial pour isoler la copie des roles applicatifs.

T0 est le point de coherence SCN 2467516, avec son horodatage UTC observe. Le dump T0 utilise FLASHBACK_SCN. Le temps de fin d'export n'est pas le point de sauvegarde. Les deux essais utilisent le meme dump T0 et le meme lot de trois nouvelles commandes. T1 est observe apres le COMMIT des ajouts et avant la suppression.

| Variante | T0 UTC | T1 UTC | Fenetre T1-T0 (s) | Duree jusqu'a validation des donnees (s) |
|---|---|---|---:|---:|
| replace | 2026-12-19 18:33:23.205983 | 2026-12-19 18:35:06.090396 | 102.884413 | 73.390804 |
| truncate | 2026-12-19 18:33:23.205983 | 2026-12-19 18:37:03.821688 | 220.615705 | 51.670107 |

Les horaires sont conserves en UTC pour le calcul, avec le fuseau indique explicitement. En Africa/Casablanca, ajouter une heure pour ces dates. Les durees de donnees comprennent la preparation des FK, le processus impdp, la revalidation et les controles, ainsi que les delais d'orchestration. Les journaux Data Pump indiquent 45 secondes pour le job REPLACE et 23 secondes pour le job TRUNCATE. Une seule repetition a ete mesuree par variante. Cela ne constitue pas un benchmark general. Le RTO complet des vues/services n'est pas atteint et n'est pas chiffre.

| Table | Reference | Apres incident | Apres REPLACE | Apres TRUNCATE |
|---|---:|---:|---:|---:|
| CLIENTS | 20000 | 20000 | 20000 | 20000 |
| CATEGORIES | 30 | 30 | 30 | 30 |
| PRODUITS | 5000 | 5000 | 5000 | 5000 |
| COMMANDES | 200000 | 183575 | 200000 | 200000 |
| LIGNES_COMMANDE | 899211 | 825282 | 899211 | 899211 |
| COMMERCE_PROJECT_MARKER | 1 | 1 | 1 | 1 |

La suppression de juillet 2025 a retire 16428 commandes et 73932 lignes dans chaque essai. Les trois commandes nouvelles sont hors de ce mois. Apres retour a T0, les IDs 900000001, 900000002 et 900000003 sont absents. Le RPO observe en volume est donc trois commandes et trois lignes (produit 1, quantite 2, prix 143.51 chacune, total 861.06). La fenetre T1-T0 est fournie comme exposition temporelle de la sauvegarde. La seconde fenetre est plus longue parce que le meme dump a ete reutilise pour le second essai.

Les 24 totaux de controle mensuels sont identiques entre reference et deux restaurations. La comparaison automatique porte sur le mois, le nombre de commandes et lignes, les quantites et le montant a deux decimales. Chaque restauration compte 34 contraintes ENABLED VALIDATED, zero orphelin sur les quatre FK, et zero commande sans ligne ou montant NULL/negatif. Voir incident_monthly_comparison.log et les trois snapshots.

REPLACE recree les tables, index et contraintes a partir du dump. Les quatre FK de la copie ont ete retirees avant cette variante puis recreees par impdp. Cette operation a invalide les vues dependantes, observe au controle final. TRUNCATE avec CONTENT=DATA_ONLY conserve la structure et les index. Les quatre FK de la copie ont ete desactivees puis reactivees avec ENABLE VALIDATE. Cette variante ne recompile pas les vues deja invalidees par REPLACE. Pour une structure deja conforme et une restauration de donnees, le choix propose est TRUNCATE DATA_ONLY avec gestion et validation des FK. Le schema final n'est pas declare integralement retabli tant que les vues restent INVALID.

FLASHBACK TABLE aurait pu viser le point juste avant la suppression, apres les trois nouvelles commandes, a condition de disposer de l'undo et des prerequis dont ROW MOVEMENT. AS OF TIMESTAMP aurait permis de lire les lignes historiques puis de preparer une recuperation selective en preservant les ajouts. RMAN PITR peut restaurer des sauvegardes et appliquer les redo jusqu'au point choisi avant l'incident, sous reserve des sauvegardes et journaux necessaires. Ces approches auraient pu reduire la perte temporelle, mais aucune reduction de duree n'a ete mesuree ni garantie ici. Aucune n'a ete executee.

Sources Oracle consultees :
- https://docs.oracle.com/en/database/oracle/oracle-database/19/sutil/datapump-import-utility.html
- https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/FLASHBACK-TABLE.html
- https://docs.oracle.com/en/database/oracle/oracle-database/21/bradv/rman-performing-flashback-dbpitr.html

Les identifiants ont ete demandes par invite masquee pour les connexions applicatives. Data Pump a utilise l'authentification OS SYSDBA dans FREEPDB1. Aucun mot de passe en clair n'a ete ecrit. Les dumps contiennent les metadonnees de compte et doivent rester proteges. Le compte incident cree par impdp a herite de l'authentification du compte exporte, conformement au choix de reutilisation du mot de passe source.

Aucune modification de donnees de COMMERCE_APP, COMMERCE_TEST ou COMMERCE_RESTORE_CHECK n'a ete effectuee. Les seules ecritures applicatives hors incident etaient les INSERT operateur explicitement autorises puis annules. Aucun nettoyage n'a ete execute.
