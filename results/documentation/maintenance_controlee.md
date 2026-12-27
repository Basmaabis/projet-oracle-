# Maintenance controlee

COMMERCE_APP reste verrouille hors maintenance. Les comptes applicatifs utilisent leurs droits objet existants.

1. SYSDBA verifie FREEPDB1, la demande de changement et une sauvegarde adaptee.
2. SYSDBA execute ALTER USER COMMERCE_APP ACCOUNT UNLOCK.
3. Le mainteneur saisit son secret a une invite masquee. SYSDBA accorde uniquement les privileges temporaires explicitement approuves pour cette maintenance.
4. Le mainteneur execute la modification et les validations. Les DDL Oracle ont des commits implicites.
5. SYSDBA revoque les privileges temporaires et execute ALTER USER COMMERCE_APP ACCOUNT LOCK, y compris apres un echec.
6. Le mainteneur ferme sa session. ACCOUNT LOCK ne termine pas les sessions deja ouvertes. SYSDBA verifie le statut et les privileges finaux.

Aucun deverrouillage execute pendant cette finalisation.
