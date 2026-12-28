# Expérience sur ORCL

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
