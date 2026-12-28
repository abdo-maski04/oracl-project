# Campagne sur PC1

Utiliser le lanceur pour le parcours normal. Le détail des scripts ci-dessous sert à auditer les étapes, sans les relancer en double. Le compte APP_OWNER1 doit être disponible, sans transaction ouverte. Le jeu de données doit rester stable. Un seul membre pilote les mesures pendant une fenêtre convenue avec le binôme.

1. Lancer .\Oracle.cmd installation, puis .\Oracle.cmd avant seulement après vérification des triggers et autorisation des lots d'essai annulés. Ne pas exécuter si l'index existe. Les 25 temps anciens restent la référence. Les plans recueillis aujourd'hui sont estimés et ne reconstituent pas les plans réellement employés lors des mesures historiques.
2. Examiner le journal avant et le quota. Contrôler les cinq plans et les lots avec index_present=NON. Le lanceur ne crée aucun index. Après validation de la référence et coordination du changement persistant, lancer séparément la commande suivante une seule fois et quitter SQL*Plus après le contrôle du segment.

~~~powershell
sqlplus -L APP_OWNER1@//127.0.0.1:1521/orcl '@sql/10_indexes_candidats.sql'
~~~

3. Exécuter .\Oracle.cmd apres puis, si les temps et sommes concordent, .\Oracle.cmd reecriture. Contrôler les quatre différences MINUS nulles. Chaque étape validée B ou C produit les CSV horodatés temps, plans et insertions dans preuves/03_optimisation. Les gains de durée sont positifs quand les temps baissent. Le surcoût d'écriture est positif quand les temps augmentent.
4. La phase 07 exécute les mêmes scénarios hors chronométrage et relève les différences de session logical reads via V$MYSTAT et V$STATNAME. Le coût de consultation du compteur peut être inclus. Il ne s'agit pas de lectures physiques ou d'un plan réel. Si les vues sont interdites, les lectures restent NON TESTÉES, sans changement de privilèges. Le hash compare les plans estimés. Examiner aussi les opérations, les filtres et les coûts dans les journaux.
5. Les essais passent par la même campagne locale. Un dossier perdu ou modifié invalide la comparaison. Ne pas tenter de reconstruire une référence antérieure par suppression d'index.

## Détail technique des scripts

La référence contient 25 temps validés. Ne pas la rejouer. Chaque script de mesure écrit un journal local horodaté dans preuves/03_optimisation/. Ouvrir SQL*Plus depuis la racine avec sqlplus -L APP_OWNER1@//127.0.0.1:1521/orcl. Saisir le secret uniquement dans l'invite masquée. Utiliser une session neuve sans transaction en attente. Conserver les mêmes données, paramètres, statistiques de tables et conditions de charge. Fixer avec le binôme une fenêtre sans écritures ni autre DDL.

## A — avant l'index

Vérifier les comptages, les index existants et les statistiques. Si le candidat existe, suspendre la phase A. Ne pas le supprimer. Les plans capturés aujourd'hui seront des estimations EXPLAIN PLAN actuelles, distinctes des plans réels historiques. Conserver les cinq plans R1 (51 et 18404), R2 (année et novembre), R3 (trimestre). Contrôler que DBMS_XPLAN affiche un plan pour chaque cas. Le script 06 insère puis annule chaque lot par retour au point de sauvegarde. Réserver ce test au laboratoire.

~~~sql
@mesures/01_plans_reference.sql
@mesures/06_cout_index_insertion.sql
~~~

## B — changement partagé après revue de A

Valider les cinq plans, les cinq insertions chronométrées sans candidat et la référence Python. Vérifier l'espace et le quota. L'index est un DDL persistant avec validation implicite. Après coordination seulement, lancer une seule fois la première ligne. L'index existant sur le client est préservé. Les statistiques du nouvel index seul sont collectées.

~~~sql
@sql/10_indexes_candidats.sql
@mesures/03_plans_apres_index.sql
@mesures/02_mesurer_5fois.sql
@mesures/06_cout_index_insertion.sql
~~~

## C — réécriture

Exiger zéro commande sans ligne et quatre différences nulles dans le premier journal, deux sens pour chaque client. Le tri secondaire par identifiant rend le top 20 déterministe. Comparer ensuite la variante au cas indexé.

~~~sql
@sql/11_equivalence.sql
@mesures/04_plan_r1_recrit.sql
@mesures/05_mesurer_r1_recrit.sql
~~~

## Calcul hors Oracle

~~~powershell
python mesures/analyser.py
$d = 'preuves/03_optimisation'
$i = Get-ChildItem $d/chrono_index_*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$r = Get-ChildItem $d/chrono_r1_recrit_*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
python mesures/analyser.py --index $i.FullName --rewrite $r.FullName
~~~

Vérifier que les deux fichiers correspondent à la même campagne. L'analyseur exige cinq passages après chauffe, sans erreur Oracle, avec mêmes cardinalités et sommes. Un gain négatif indique un ralentissement. Les sommes ne remplacent pas MINUS. Comparer à part les médianes des cinq INSERT de 10 000 commandes avec et sans index, hors rollback, et relever sa taille. Les gains de lecture ne justifient pas seuls son maintien.

Calcul du surcoût avec les chemins des deux journaux du test 06, dans cet ordre : python mesures/cout.py SANS.log AVEC.log.

## Relecture après index et durées sous résolution

Depuis la racine, .\\Oracle.cmd revalider relit les derniers fichiers avant et après de la campagne, vérifie leurs empreintes, les plans, les cinq lots d’insertion, les 25 passages, les cardinalités et les sommes. Aucune connexion Oracle. La fiche de validation distincte laisse le journal et le statut initial intacts. La commande .\\Oracle.cmd bilan affiche le résultat de la relecture.

Un zéro enregistré signale une durée sous la résolution du chronomètre. Le CSV garde sa valeur brute, indique le passage et laisse vides les gains qui dépendent de cette série. La moyenne et la médiane affichées décrivent les enregistrements bruts. Aucun seuil exact de résolution ne peut être déduit des trois décimales imprimées.

Pour une mesure complémentaire facultative, exécuter @mesures/08_r1_typ_lots.sql dans une nouvelle session SQL*Plus APP_OWNER1. Un lot de chauffe précède cinq lots de 100 exécutions de R1_TYP. Chaque exécution contrôle les quatre lignes et la somme. Diviser le temps total du lot par 100 réduit l’effet de quantification. Cette estimation inclut la boucle, les lectures et les vérifications. Ne pas la substituer aux passages individuels ni la mélanger à leur historique.
