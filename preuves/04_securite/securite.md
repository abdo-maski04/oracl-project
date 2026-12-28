# Contrôles de sécurité

Revue statique réalisée. Cinq GRANT SELECT ciblent les vues de reporting. Aucun GRANT DELETE, SELECT direct sur CLIENTS ou EXECUTE de la variante vulnérable dans le script de droits. Les anciens GRANT éventuels restent à examiner. La vue clients proposée ne contient que l'identifiant, qui reste corrélable. La procédure de recherche liée peut retourner des noms à l'opérateur autorisé. Réexaminer ce besoin avec le responsable.

## Vérifications locales dans des sessions séparées

À partir de la racine, après contrôle DBA des comptes et des objets existants, utiliser les invites masquées. Une connexion échouée doit interrompre les essais.

~~~powershell
sqlplus -L "/ as sysdba" '@admin/03_audit_verifier.sql'
sqlplus -L APP_REPORTING@//127.0.0.1:1521/orcl '@tests/test_role_reporting.sql'
sqlplus -L APP_OPERATEUR@//127.0.0.1:1521/orcl '@tests/test_role_operateur.sql'
sqlplus -L APP_OWNER1@//127.0.0.1:1521/orcl '@sql/07_test_injection.sql'
~~~

- Rôles et profil — NON TESTÉ. Vérifier l'existence des objets source avant d'interpréter ORA-00942. Le contrôle UPDATE vise zéro ligne. Examiner les déclencheurs d'instruction avant le test. Les scripts de droits ne retirent aucun accès existant. Aucun changement automatique de compte.
- Liaison — NON TESTÉ. Vérifier la source réellement en place avant le test. La donnée reste séparée du texte SQL grâce à USING. Comparer un nom synthétique existant et un nom contenant une apostrophe. La procédure vulnérable est exclue de l'installateur. Démonstration comparative vulnérable NON TESTÉE. Ne pas publier cette procédure. Si elle existe encore, contrôler ses droits et demander une décision DBA.
- Audit — NON TESTÉ. Lire les politiques existantes et le profil avant tout changement. Une fois le DBA d'accord, isoler les essais 06 des chronos de l'index. Noter l'état initial de POL_INSERT_LIGNES_ECOM, mesurer cinq lots en état OFF et ON en alternant les séries, puis faire rétablir l'état initial par le DBA. Comparer les médianes et compter les traces par fenêtre. Les 10 000 lignes d'une seule instruction ne représentent pas 10 000 événements. Le test 10 cible zéro ligne et ne prouve aucune suppression réelle. Ne publier ni requêtes brutes ni identifiants personnels.

## Exécution contrôlée
Sur PC1, utiliser séparément .\\Oracle.cmd reporting, .\\Oracle.cmd operateur et .\\Oracle.cmd liaison, uniquement avec les comptes actifs. Le rôle reporting doit voir la seule colonne ID_CLIENT dans la vue clients, sans accès aux cinq tables de base ni privilège général ANY. Toute divergence nécessite une revue DBA. Ces contrôles n'altèrent aucun droit. La commande .\\Oracle.cmd audit collecte seulement les traces du laboratoire avec le compte DBA local. Le verrouillage et la démonstration comparative restent NON TESTÉS.
