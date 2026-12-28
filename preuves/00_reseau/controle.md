# Réseau — 28 décembre 2026
lsnrctl services via IPC indique orcl READY, gestionnaire DEDICATED ready, deux connexions établies et zéro refus signalé par ce gestionnaire. TCP local 1521 interdit à la session de travail. Connexion SQL de PC2 NON TESTÉE. Ces compteurs ne permettent pas d'identifier le client.

Nouvelle vérification du poste serveur. Le test TCP sur son adresse Wi-Fi renvoie AccessDenied dans cette session. La connexion locale par authentification Windows échoue avec ORA-12546 et SP2-0751 avant toute requête. Ce résultat ne diagnostique pas le pare-feu de PC2.

## Contrôle de migration
28 décembre 2026, 11 h 53 sur le poste de développement. Le test Windows TcpClient.Connect vers le service du serveur (port 1521) a renvoyé AccessDenied. Aucune session applicative ouverte et aucune requête envoyée. L’authentification n’a pas été tentée. Vérification fonctionnelle Oracle de la nouvelle campagne — NON TESTÉE.
