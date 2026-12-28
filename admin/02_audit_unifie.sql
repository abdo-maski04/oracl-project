whenever sqlerror exit failure rollback
-- DBA avec AUDIT_ADMIN, base 19c avec audit unifie disponible.
-- Dans les environnements depourvus de ce droit, conserver en exemple
-- et signaler les limitations dans le rapport. Ne pas inventer de logs.
CREATE AUDIT POLICY POL_SUPPRESSIONS_ECOM
  ACTIONS DELETE ON APP_OWNER1.COMMANDES,
          DELETE ON APP_OWNER1.LIGNES_COMMANDE;
AUDIT POLICY POL_SUPPRESSIONS_ECOM;

-- Cela audite TOUT UPDATE de PRODUITS, pas juste PRIX_COURANT.
-- Un audit a colonne plus precis est possible par DBMS_FGA si autorise.
CREATE AUDIT POLICY POL_PRODUITS_UPDATE
  ACTIONS UPDATE ON APP_OWNER1.PRODUITS;
AUDIT POLICY POL_PRODUITS_UPDATE;

-- Politique separee pour les echecs de connexion.
-- Si ORA_LOGON_FAILURES est deja activee, relever cet etat plutot
-- que creer une politique redondante en production.
CREATE AUDIT POLICY POL_ECHECS_CONNEXION ACTIONS LOGON;
AUDIT POLICY POL_ECHECS_CONNEXION BY APP_OPERATEUR, APP_REPORTING WHENEVER NOT SUCCESSFUL;

-- Les traces de l'audit unifie peuvent avoir une latence de publication.
SELECT policy_name, enabled_option, entity_name FROM audit_unified_enabled_policies where policy_name like 'POL_%ECOM' or policy_name='POL_ECHECS_CONNEXION';

-- Politique complementaire pour MESURER le cout de l'audit des INSERT de lignes.
CREATE AUDIT POLICY POL_INSERT_LIGNES_ECOM
  ACTIONS INSERT ON APP_OWNER1.LIGNES_COMMANDE;
-- NON ACTIVE PAR DEFAUT : la demarche OFF/ON est dans les tests.
