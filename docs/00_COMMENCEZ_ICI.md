# ORCL 19c · Marche à suivre

Depuis la racine du dépôt officiel [oracle-project](https://github.com/abdo-maski04/oracle-project), travailler uniquement sur main. PC1 héberge ORCL non-CDB, service orcl sur 1521. APP_OWNER1 est le propriétaire actif. Le compte historique APP_OWNER est distinct. Aucune réinstallation ni création de compte. Les cinq tables sont déjà chargées.

## Premier contrôle sur PC1

Ouvrir PowerShell dans la racine, avec SQL*Plus 19c et Python 3.10 ou supérieur dans le PATH. Choisir une phase à la fois. La console demande le secret SQL*Plus en saisie masquée pour chaque compte applicatif. Ne pas utiliser de transcription. Le secret précédemment communiqué doit être renouvelé hors journal. Si Windows bloque les fichiers ps1, utiliser .\Oracle.cmd installation et remplacer installation par le nom de phase voulu.

~~~powershell
.\Oracle.ps1 bilan
.\Oracle.ps1 installation
~~~

Si installation réussit, conserver le fichier local et examiner la liste des index. Le contrôle exige cinq tables dans TS_PROJET_ORACLE, 15 contraintes nommées, un quota de 512 Mio sans privilège illimité et les cardinalités de référence. Un écart doit être expliqué, sans recréer le schéma. La phase facultative reseau vérifie la session locale. Elle ne teste pas PC2.

## Phases séparées

| Phase | Session | Portée |
|---|---|---|
| administration | DBA Windows local | Inventaire des tablespaces, profils, rôles et quotas |
| avant | APP_OWNER1 | Plans estimés avant index et cinq lots de 10 000 insertions annulées après chauffe |
| apres | APP_OWNER1 | Après création manuelle du candidat uniquement, plans, séries chronométrées et lots annulés |
| reecriture | APP_OWNER1 | Équivalence R1, plans de la variante et dix mesures |
| reporting | APP_REPORTING | Vues, refus et requêtes métier |
| operateur | APP_OPERATEUR | Accès et refus avec UPDATE de zéro ligne |
| liaison | APP_OWNER1 | Test de la procédure liée existante |
| audit | DBA Windows local | [Validation des politiques avec INSERT OFF](../admin/ORCL19.md#audit-unifié) et collecte des traces |
| reprise | DBA Windows local | Lecture des prérequis Data Pump seulement |

Pour administration et reprise, PASS signifie que la collecte s’est terminée. Pour audit, PASS exige la validation des politiques et la fin du contrôle. Les événements et les coûts restent à examiner séparément. Le contenu doit être examiné indépendamment. Les rôles doivent être actifs avant leurs tests. Vérifier les déclencheurs et disposer d’une session de laboratoire dédiée avant les essais avec DML. Le lanceur ne modifie ni les droits ni l’audit. Il ne crée pas d’index, ne lance pas Data Pump et ne simule aucun incident.

## Traçabilité

Une phase crée un CSV horodaté dans son dossier de preuves. Les scripts exacts, fichiers .lst et fiches JSON restent dans sessions/orcl19, ignoré par Git. Les bilans reposent sur le dernier essai et vérifient l’empreinte du fichier réel. Un échec avant connexion peut ne produire aucun spool. Conserver uniquement les codes d’erreur dans les synthèses. Un PASS sur une autre machine ou une ancienne campagne ne remplace pas le contrôle courant.

Consulter [le protocole expérimental](../mesures/ORDRE_EXPERIENCES.md), [les contrôles DBA](../admin/ORCL19.md) et [la reprise](../backup/RUNBOOK_RECUPERATION.md). Fournir les CSV vérifiés au binôme. Les logs complets restent sur PC1.
