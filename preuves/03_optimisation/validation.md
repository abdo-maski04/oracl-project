# Contrôle hors Oracle
Le fichier original suivi par Git (objet e3474f4dc64bbd842264d91bd44372679d2ef01b) est inchangé depuis 76fc884. L'analyseur retrouve 25 mesures, cinq passages par cas, avec sommes et cardinalités stables. Les cinq moyennes concordent avec les valeurs fournies. Les tests locaux rejettent un passage manquant, un doublon, une somme instable, une erreur SQL et un décalage de somme constant. Le CSV reprend les valeurs observées en millisecondes. La somme de R3 est une quantité, les autres sommes sont monétaires.

Le contrôle statique trouve cinq EXPLAIN PLAN dans chaque phase A et B et deux pour la variante. Plans Oracle, index, nouveaux temps, équivalence et surcoût d'insertion — NON TESTÉS. Aucun gain annoncé.
