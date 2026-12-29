# Finalisation technique - ORCL / APP_OWNER1

Aucune execution Oracle pendant cette intervention. Les 825 030 lignes, la reussite de T0 et les 25 secondes sont des informations fournies par l'utilisateur ; elles ne sont pas des resultats produits ici. Seul l'import Data Pump a ete chronometre : 25 s. RTO et RPO complets NON TESTES.

## Commandes sans ecriture en base

Depuis la racine du depot, dans PowerShell :

```powershell
python -m unittest discover -s tests -p test_campagne.py
.\Oracle.cmd bilan
sqlplus /nolog
```

Dans SQL*Plus, utiliser la methode de connexion habituelle, sans stocker de secret dans les commandes ou fichiers. Sous APP_OWNER1 sur ORCL, dans une session neuve :

```sql
@mesures/07_lectures.sql
exit success rollback
```

Le garde est relatif au script (`@@../sql/garde_projet.sql`). Le spool horodate est cree dans preuves/03_optimisation ; lancer depuis la racine. Une chauffe et cinq repetitions pour chacun des cinq scenarios donnent 25 lignes LECTURES. Les compteurs incluent le travail du protocole de session : ne pas les confondre avec un compteur extrait du plan. Les droits de lecture de V$MYSTAT et V$STATNAME doivent deja exister ; aucun GRANT automatique. LECTURES_INDISPONIBLES signifie NON TESTE, pas zero.

```powershell
python mesures/exporter_lectures.py preuves/03_optimisation/lectures_HORODATAGE.log preuves/03_optimisation/lectures_HORODATAGE.csv
```

Session deja habilitee a lire les deux schemas, ALL_CONSTRAINTS et DBA_SEGMENTS :

```sql
@backup/06_preuves_t0.sql
```

Le script compare les cinq tables dans les deux sens et collecte contraintes et tablespaces. Il ne restaure rien. Les ecarts peuvent traduire une evolution legitime depuis T0 : les examiner, ne pas corriger automatiquement. MINUS suppose ici les cles primaires existantes ; conserver leur etat ENABLED/VALIDATED. Les sommes des comptages attendues sont 825030 si les deux schemas sont toujours au meme etat. Les logs expdp/impdp originaux restent necessaires pour prouver le T0 et les 25 s. Les parametrages export/import utilisent le meme dump, DP_ECOM, le remapping APP_OWNER1:APP_RESTORE et TS_PROJET_ORACLE:TS_REPRISE. Verifier ce tablespace source dans le log d'export. INCLUDE=TABLE cible les tables et leurs dependances, pas une reprise complete des comptes et politiques.

## Mesures DML : validation requise avant execution

06_cout_index_insertion insere 10000 commandes, une chauffe puis cinq essais, rollback apres chaque lot. Il ne cree ni ne retire l'index. Les phases Oracle.cmd avant/apres le contiennent : elles sont donc bloquees par defaut. Oracle.cmd et ses arguments restent inchanges. Apres accord explicite, une modification revue de `define validation_dml = NON` en `OUI` permettrait les mesures ; ne pas le faire sans accord. Ne pas rejouer une phase AVANT sur la base deja indexee ni retirer l'index pour reconstituer artificiellement un resultat manquant. Utiliser une copie isolee autorisee pour une nouvelle comparaison sans/avec index.

Controles ajoutes : plage d'identifiants libre, parents presents, absence de triggers actifs, index valide et visible si present, comptage global identique et aucun identifiant residuel apres rollback. Toute exception provoque rollback puis erreur. Session neuve exclusivement, sans transaction utilisateur en cours, sans ecritures concurrentes. Les rollbacks ne suppriment pas les traces d'audit ni tous les effets physiques (undo/redo/cache/allocation) : garder memes conditions pour les essais. Conserver les cinq valeurs, mediane, moyenne et surcout via mesures/cout.py avec deux vrais logs ; pas de resultat sans/avec deduit de l'etat courant.

admin/06 mesure un INSERT de 10000 lignes apres creation transactionnelle de 10000 parents. Il controle les parents, triggers, collisions, lot et retour des comptages apres rollback, avec bornes temporelles et SESSIONID. Il reste bloque comme la mesure index. Les campagnes OFF et ON doivent avoir memes index, donnees, charge et protocole ; faire une chauffe puis cinq sessions mesurees par etat, etiqueter OFF/ON dans le tableau de rapport et garder chaque log. Les temps et les volumes d'audit sont deux observations distinctes.

## Audit : preparation uniquement

07 et 08 sont bloques avant toute instruction NOAUDIT/AUDIT. Seul un administrateur deja habilite (AUDIT_ADMIN ou privilege AUDIT SYSTEM adapte) peut envisager leur execution apres validation explicite et revue de la portee actuelle. Relever avant intervention les definitions et activations dans AUDIT_UNIFIED_POLICIES et AUDIT_UNIFIED_ENABLED_POLICIES ; conserver l'etat exact et prevoir son retablissement apres accord. Le script 03 exige INSERT OFF : ne pas lancer Oracle.cmd audit pendant la mesure ON. Les trois politiques obligatoires ne doivent pas changer.

09 exige les vues d'audit accessibles a un compte existant habilite (AUDIT_VIEWER ou equivalent). Il demande debut/fin avec fuseau et SESSIONID releves par 06, et filtre aussi schema, objet et action. Lancer dans une session neuve depuis la racine. Attendre la visibilite des traces avant collecte finale ; aucun flush ni purge automatique. Une politique peut produire une entree par instruction plutot que par ligne ; d'autres politiques peuvent auditer en OFF.

10 est bloque : il contient un UPDATE et un DELETE a predicat faux. Aucun DELETE n'est autorise dans cette mission. Des evenements UPDATE/DELETE temoins exigeraient une validation distincte dans un laboratoire isole ; un SELECT ne prouve pas ces politiques. Pas de tentative de connexion volontairement echouee ni de secret manipule ici.

## Lecture du bilan et pieces manquantes

PASS = controles automatises precis de la phase reussis ; jamais validation globale du projet. Audit PASS valide la configuration attendue OFF, pas les evenements ni son cout. Administration et reprise affichent COLLECTE UNIQUEMENT, y compris pour les anciens PASS dont le journal est intact. NON TESTE = absence de mesure ou controle non realise. Les anciennes preuves CSV/JSON restent intactes. La commande bilan ne se connecte pas a Oracle.

| Piece | Statut dans cette intervention | Preuve a conserver |
|---|---|---|
| Lectures des cinq scenarios | NON TESTE | Log sans erreur et CSV 25 lignes |
| Cout index sans/avec | NON TESTE | Deux logs autorises, cinq essais chacun et controles rollback |
| Cout audit OFF/ON | NON TESTE | Etat des politiques, dix logs mesures, bornes et sessions |
| Evenements temoins audit | NON TESTE | Traces reelles et actions autorisees correspondantes |
| Restauration T0 | Reussite declaree par utilisateur | Logs export/import originaux, preuve des 25 s, cinq comptages, ecarts, contraintes et tablespaces |
| Reprise Oracle.cmd | COLLECTE UNIQUEMENT | Repertoire et droits collectes, aucune preuve de restauration |
| RTO/RPO complets | NON TESTE | Aucun exercice d'incident a lancer dans cette mission |

Ne pas lancer les scripts backup 02, 02b ou 04, de nouvel import, ni le calcul de reprise avec des dates inventees. Le runbook historique decrit un exercice distinct soumis a autorisations ; il ne constitue pas la preuve de la restauration deja realisee. Aucun commit ou push realise.


## Export du bilan et preconditions audit

```powershell
.\Oracle.cmd bilan --csv-bilan preuves/bilan_final.csv
```

Le CSV reprend uniquement les resultats locaux des phases, avec chemin et empreinte du journal ; un fichier existant est refuse. Changer le nom pour une nouvelle collecte. Les controles NON TESTES de cout audit, evenements et RTO/RPO restent decrits dans le tableau ci-dessus : ils ne sont pas des phases du pilote.

Avant toute campagne audit, dans une session neuve deja habilitee aux vues indiquees :

```sql
@admin/11_preconditions_mesures_audit.sql
```

Ce relev? ne cree aucun droit et ne change aucune politique. Un refus de lecture est un prerequis manquant, pas une raison d'accorder automatiquement des privileges. Le compte utilise pour collecter ces vues peut etre distinct d'APP_OWNER1, qui execute les mesures autorisees. Le mode Unified Auditing, les politiques, leurs portees, les triggers et les index sont conserves dans un log horodate. La collecte des volumes reste :

```sql
@admin/09_audit_volume_admin.sql
```

Renseigner uniquement les bornes et SESSIONID d'une mesure reelle. Conserver l'identifiant de base et utiliser la meme horloge/session timezone pour les comparaisons temporelles.
