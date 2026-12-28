# Administration et optimisation Oracle
## 01 / Cadre du projet
Une boutique en ligne conserve ses commandes et leurs lignes de vente. Le projet étudie trois questions. Peut-on accélérer la consultation des commandes récentes sans pénaliser les écritures ? Quels droits donner au binôme pour analyser les ventes ? Que peut-on récupérer après une erreur métier ?

### Installation retenue
Le serveur Windows héberge Oracle Database 19c, instance ORCL non-CDB. Le service orcl écoute sur le port 1521. Le propriétaire actif indiqué par le binôme est APP_OWNER1. APP_OWNER appartient à une étape antérieure et doit rester intact. La séparation entre ces deux comptes conditionne la validité des tests.

### Résultats disponibles
|Indicateur|Valeur|Source|
|---|---|---|
|Lignes chargées|825 030|Capture des cinq comptages|
|Datafile du projet|576 Mio fixes|Relevé DBA du tablespace|
|Mesures de référence|25|Sortie SQL*Plus validée|
|Temps médian maximal|774 ms|R2 sur douze mois|
|Après index et reprise|NON TESTÉ|Session Oracle requise|

### Périmètre de la validation
Les résultats proviennent des pièces conservées dans le dépôt et des relevés locaux. Le traitement des temps a été reproduit hors Oracle. La session de développement ne peut pas ouvrir la connexion TCP. Le statut READY du listener ne prouve pas une connexion du PC2. Le rapport distingue les opérations attestées et celles qui restent à conduire.

Équipe LSI, décembre 2026. Noms des deux membres à renseigner avant remise. Le support original du sujet n’était pas disponible pour une vérification finale du barème.

## 02 / Modèle et intégrité
Le modèle distingue le catalogue courant des ventes historiques. Le prix enregistré sur la ligne de commande conserve la valeur au moment de l’achat. Utiliser le prix courant du produit pour reconstituer le chiffre d’affaires modifierait les ventes passées après chaque changement de tarif.

### Volumes relevés après chargement
|Table|Lignes|Rôle dans le modèle|
|---|---|---|
|CLIENTS|20 000|Acheteurs synthétiques|
|CATEGORIES|30|Regroupement du catalogue|
|PRODUITS|5 000|Référence et prix courant|
|COMMANDES|200 000|Client, date et statut|
|LIGNES_COMMANDE|600 000|Produit, quantité et prix de vente|
|Ensemble|825 030|Cinq tables|

### Ce que prouvent les comptes
Le rapport entre lignes et commandes est exactement de trois en moyenne. Il ne prouve pas que chacune possède trois lignes. Le contrôle proposé regroupe une jointure externe par commande et recherche les groupes de taille différente de trois. Une commande sans ligne pourrait modifier le résultat de la réécriture R1.

### Tests à conserver
Relever les clés et contraintes actives, les orphelins, les doublons, la distribution des ventes, les grands clients et le taux d’annulation. Contrôler séparément les valeurs négatives, les références absentes et l’unicité. Les statistiques ont été collectées selon le binôme. Leur date et les distributions effectives restent à relever.

Source principale — preuves/01_installation/chargement_reussi.PNG. Le contrôle courant tests/etat_installation.sql reste à effectuer dans le schéma actif.

## 03 / Stockage et habilitations
Le diagnostic historique de USERS indiquait 5 Mio alloués et 2,2 Mio libres. Son extension automatique aurait partagé le risque de croissance avec les comptes existants. Le projet dispose donc d’un fichier dédié de taille fixe.

### Lecture des éléments d’administration
|Contrôle|État|Interprétation|
|---|---|---|
|Préconditions initiales|Valeur 1|Capture SQL*Plus 19.3|
|TS_PROJET_ORACLE|ONLINE|Relevé 02_tablespace.lst|
|Extension automatique|NO|Taille fixe de 576 Mio|
|Quota APP_OWNER1|NON TESTÉ|Cible de 512 Mio|
|Profil APP_OWNER1|NON TESTÉ|Vérifier le compte actif|

### Budget avant création d’index
Le plafond envisagé laisse 64 Mio entre quota et taille du fichier. Cet écart ne représente pas le libre actuel. Comparer les segments déjà alloués, le quota restant, les extents libres et l’espace Windows. TEMP, UNDO, fichiers d’audit et exports ont des besoins distincts. Suspendre la création si la marge est insuffisante.

### Accès du binôme
Le poste client doit utiliser le service orcl et un compte applicatif de lecture. Le contrôle distant doit montrer le nom du service et le rôle actif, sans exposer le réseau local ni les identifiants. Un filtre de pare-feu ne garantit pas le chiffrement de la session.

Le relevé 03_comptes.lst documente des comptes initialement verrouillés. Il ne prouve ni l’état actuel de APP_OWNER1 ni la disponibilité d’un compte client. Relire admin/verifier_orcl19.sql avant toute décision.

## 04 / Performances de référence
Chaque scénario exécute un passage de chauffe puis cinq passages mesurés. La procédure parcourt les résultats et relève la durée côté serveur avec SYSTIMESTAMP. Les requêtes portent sur 2025. R1 couvre l’année, R2 novembre ou l’année, R3 le dernier trimestre.

### Mesures observées en millisecondes
|Scénario|Lignes|Moyenne|Médiane|Minimum|Maximum|
|---|---|---|---|---|---|
|R1_GROS|20|228|226|179|267|
|R1_TYP|4|233,8|247|199|257|
|R2_1MOIS|30|321,4|331|271|343|
|R2_12MOIS|360|773,4|774|723|824|
|R3_3MOIS|10|370,6|366|355|407|

### Lecture des résultats
La médiane de R2 passe de 331 ms pour novembre à 774 ms sur un an, soit environ 2,34 fois plus. La sortie passe de 30 à 360 groupes. Sans plan et sans compteur de lectures, ce rapport ne permet pas de distinguer le coût de la jointure de celui de l’agrégation.

Les clients 51 et 18404 renvoient respectivement 20 et 4 lignes. Le second a pourtant une médiane supérieure de 21 ms. Les intervalles de temps se chevauchent. Le nombre de lignes affichées ne suffit pas à expliquer le travail effectué avant le tri et la limitation.

### Stabilité des contrôles
Pour les cinq répétitions de chaque cas, la cardinalité et la somme sont stables. Les totaux R1 valent 20 689,94 et 3 352,56. R2 totalise 20 489 176,48 et 101 180 428,01. R3 cumule 10 472 unités. Ces sommes ne démontrent pas l’égalité ligne à ligne.

Source — chrono_avant_index_VALIDE.txt, socle aa8a2c8 du dépôt oracle-project. Les statistiques et la vérification d’intégrité sont reproductibles avec mesures/analyser.py.

## 05 / Index et réécriture
L’index candidat ordonne les commandes par client, date décroissante puis identifiant décroissant. L’hypothèse est qu’une lecture ciblée évitera une partie du tri sur R1. R2 et R3 parcourent plusieurs clients, ce qui limite l’intérêt attendu du premier champ de l’index.

### Comparaison des médianes en millisecondes
|Cas|Avant|Index|Réécriture|Gain|
|---|---|---|---|---|
|R1 client 51|226|NON TESTÉ|NON TESTÉ|n.d.|
|R1 client 18404|247|NON TESTÉ|NON TESTÉ|n.d.|
|R2 novembre|331|NON TESTÉ|Hors périmètre|n.d.|
|R2 année|774|NON TESTÉ|Hors périmètre|n.d.|
|R3 trimestre|366|NON TESTÉ|Hors périmètre|n.d.|

### Ordre des expériences
Capturer les cinq plans estimés avant tout DDL, puis mesurer le coût de 10 000 insertions sans candidat. Créer seulement l’index proposé après coordination et vérification du quota. Reprendre les plans, les cinq séries et les insertions. Comparer le coût des lots sur la même session de travail, hors annulation. Relever également les octets du segment.

### Équivalence et arbitrage
Limiter d’abord aux vingt commandes puis agréger réduit potentiellement le travail. Le tri par date et identifiant tranche les égalités. Pour les deux clients, exiger zéro ligne dans les deux sens de MINUS. Calculer le gain relatif par 100 × (avant - après) / avant. Un temps supérieur donne un gain négatif. Aucun arbitrage sur l’index ne peut encore être conclu.

### Lectures logiques
Une série distincte relève les compteurs de session hors chronométrage. Comparer les médianes et les empreintes de plans. Si les vues de performance sont indisponibles, laisser les lectures en attente. Les estimations ne remplacent pas les observations.

## 06 / Sécurité et audit
Les objets restent dans APP_OWNER1. Les droits d’utilisation sont regroupés par rôle. L’attribution proposée devra être confrontée aux droits existants, y compris ceux hérités, les accès PUBLIC et les privilèges de colonne.

### Matrice proposée, application NON TESTÉE
|Profil métier|Accès proposé|Contrôle de refus|
|---|---|---|
|Reporting|Lecture de cinq vues|CLIENTS, écritures|
|Opérateur|Ventes, produits, statut|Prix, suppression|
|Propriétaire|Objets du projet|Aucun rôle DBA requis|

### Confidentialité et requêtes
La vue de clientèle proposée limite sa projection à l’identifiant. Cet identifiant reste corrélable entre commandes. Une procédure de recherche par nom n’est proposée que pour l’opérateur. Le paramètre lié sépare le texte SQL et la donnée. Le test compare une valeur connue à une valeur contenant une apostrophe. La comparaison avec une variante vulnérable reste NON TESTÉE.

### Profil et traces
Le profil historique prévoit cinq échecs et un verrouillage d’une heure. Relever les limites effectives et les événements autorisés. Une erreur de connexion isolée ne suffit pas à démontrer un verrouillage. Ne pas provoquer d’échec sur un compte partagé.

Pour l’audit unifié, distinguer la tentative de modification de son résultat. Relever l’action, l’heure, le code de retour et le périmètre de politique. Comparer les lots avec et sans audit et compter les événements. Un INSERT de 10 000 lignes peut constituer une seule instruction. Tests des rôles, événements et surcoût — NON TESTÉS.

## 07 / Reprise et décision de remise
Le plan de secours conserve une image logique cohérente du schéma à T0. Data Pump exporte les objets au SCN retenu. Les pièces et les journaux restent privés. Un fichier lisible et des métadonnées exportées ne garantissent pas une reprise utilisable.

### Séquence de validation isolée
|Étape|Preuve attendue|État|
|---|---|---|
|T0|SCN, heure, volumes, empreintes|NON TESTÉ|
|T1|Témoins après export|NON TESTÉ|
|Incident|Heure et impact validés|NON TESTÉ|
|Import|APP_RESTORE sur TS_REPRISE|NON TESTÉ|
|Retour métier|Écarts nuls et service vérifié|NON TESTÉ|

### Mesures de reprise
La simulation prévoit 100 commandes et 300 lignes témoins après T0. Ces nombres décrivent le scénario. La perte réelle dépend des témoins encore présents après reprise. Vérifier les différences en double sens, les contraintes et le chiffre d’affaires mensuel avant de conclure.

Le délai de reprise observé court du commit de l’incident au retour du service vérifié. La fenêtre de perte court de T0 à l’incident. RTO et RPO sont des objectifs auxquels comparer ces observations. Aucune durée réelle ne peut encore être communiquée.

### Conclusion
La référence expérimentale et les volumes sont documentés. Les décisions restantes portent sur l’intérêt mesuré de l’index, les droits effectifs et la capacité à reprendre les ventes. Toute simulation et tout import restent soumis à autorisation explicite sur une cible isolée. Le rapport devra être actualisé après ces validations.

Le calculateur de reprise vérifie l’ordre des horodatages et refuse un retour de service présentant des écarts d’intégrité. Les tests hors ligne valident ce calcul, sans démontrer la restaurabilité de la sauvegarde.
