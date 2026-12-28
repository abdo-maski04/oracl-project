# Connexion de deux PC a une seule instance Oracle — Procedure guidee

Le serveur est le PC1 (votre PC) et le client est le PC2 (celui du camarade). **Ces exemples supposent Windows 10/11** ; des variantes Linux/VM sont indiquees. Ne changez pas les fichiers Oracle `listener.ora` tant que le diagnostic ne montre pas la cause exacte.

## Phase A — Valider Oracle en local sur PC1 (sans ouvrir le pare-feu)

1. Ouvrir PowerShell/Invite de commandes. `where.exe sqlplus` et `where.exe lsnrctl` indiquent si les executables sont dans le PATH. S'ils sont absents, chercher Oracle Home dans l'installation existante (ou utiliser SQL Developer pour les requetes SQL). Pas besoin de reinstaller Oracle avant diagnostic.
2. Excuter `lsnrctl status` puis, si besoin, `lsnrctl services` ; noter **HOST**, **PORT** et **SERVICE_NAME** vu dans `Services Summary`. La valeur 1521 est un **defaut**, pas une certitude.
3. Dans SQL*Plus/SQLcl ou SQL Developer avec un compte ayant les droits requis, executer :

```sql
SELECT USER AS compte,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service
FROM dual;
```

ORCL est une non-CDB. Utiliser le service orcl.

4. Testez une connexion SQL au service orcl local : dans SQL Developer, Host `localhost`, Port (trouve dans listener), Service name (PDB trouve). **Ne pas confondre service et SID.**

## Phase B — Identifier les deux adresses IP privees

- **PC1 Windows :** `ipconfig` (reperer IPv4 du Wi-Fi/Ethernet actif, ex. `192.168.1.20`, pas VPN/VirtualBox/WSL).
- **PC2 Windows :** `ipconfig` aussi (ex. `192.168.1.30`).
- **Oracle dans Linux/VM :** `ip -4 addr`; noter IP de l'interface du serveur Oracle, pas seulement celle de l'hote Windows. Avec une VM en mode NAT, l'IP peut ne pas etre accessible depuis PC2 ; il faut un mode reseau adapte au LAN (bridge ou routage/port forward **uniquement local et restreint**). Ne pas choisir bridge sur un reseau public.

Les deux PC doivent etre sur un reseau de confiance permettant les communications entre appareils. Un Wi-Fi invite peut isoler les clients.

## Phase C — S'assurer que le listener peut accepter le LAN

Vérifier dans `lsnrctl status` que le listener est en ecoute sur une interface atteignable depuis PC2, pas uniquement `127.0.0.1`. Si le listener ne tourne pas ou ecoute seulement localhost, nous corrigerons cela ensemble **en fonction de la sortie exacte**. Ne pas modifier au hasard `listener.ora`.

## Phase D — Autoriser l'entree depuis PC2, sans exposer Oracle

**Apres validation des IP, de l'ecouteur et du reseau prive**, sur **PC1 Windows**, lancer **PowerShell administrateur**, en adaptant IP et PORT :

```powershell
New-NetFirewallRule -DisplayName 'Oracle_LAB_PC2' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 1521 -RemoteAddress 192.168.1.30 -Profile Private
```

Ne copier cette commande qu'apres avoir remplace `192.168.1.30` par l'IP **reelle du PC2** et 1521 par le **vrai port** ; elle n'est pas a executer en l'etat. Ne pas desactiver totalement le pare-feu, ne pas utiliser `-Profile Any`, et ne pas configurer de redirection de port Internet.

Pour supprimer plus tard la regle :

```powershell
Remove-NetFirewallRule -DisplayName 'Oracle_LAB_PC2'
```

**Linux :** le reglage depend de `firewalld` / `ufw` et du mode VM. Ne pas ouvrir le port sans avoir identifie l'adresse du PC2 et l'interface LAN.

## Phase E — Depuis PC2, tester d'abord TCP, puis la base

Dans **PowerShell PC2** :

```powershell
Test-NetConnection -ComputerName 192.168.1.20 -Port 1521
```

Adapter adresse et port aux valeurs reellement mesurees sur PC1. Le resultat attendu est `TcpTestSucceeded : True` (meme si ping ICMP echoue). Si c'est False, ne tentez pas de reparer le SQL : c'est le reseau, le pare-feu, le listener ou la VM qui bloque.

Ensuite dans **SQL Developer sur PC2** :

| Champ | Valeur |
|---|---|
| Connection Name | PROJET_ORACLE_BINOME |
| Username | APP_REPORTING (apres creation du compte) |
| Password | Renseigne localement, pas partage dans Git/Chat |
| Connection Type | Basic |
| Hostname | IP privee du PC1 |
| Port | Port du listener, souvent 1521 |
| Service Name | Service orcl trouve par `lsnrctl services`, pas le SID |

Cliquer **Test** puis **Connect**. `APP_REPORTING` n'existe qu'apres l'execution des scripts d'administration ; avant cela, ne testez que la connectivite TCP ou un compte de test explicitement cree pour ce besoin.

Depuis PC2 en session APP_REPORTING, apres installation des vues :

```sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
SELECT COUNT(*) FROM APP_OWNER1.V_REPORT_COMMANDES;
```

Le second SELECT est un test a effectuer apres que le compte/role/vues aient ete crees avec succes.

## Diagnostiquer une erreur courante

| Symptome | Cause possible / prochaine verification |
|---|---|
| `TcpTestSucceeded: False` | Mauvaise IP/port, isolation Wi-Fi, listener lie a localhost, VM NAT, pare-feu |
| ORA-12541 | Pas de listener joignable au host/port |
| ORA-12514 | Service orcl absent/non enregistre ; verifier `lsnrctl services` |
| ORA-12154 | Alias/identifiant de connexion incorrect ; essayer host/port/service |
| ORA-01017 | Login ou mot de passe incorrect |
| ORA-01031 | Droits insuffisants ; executer avec le bon compte/role |
| ORA-00942 sur un acces interdit | Peut etre **attendu** dans le test des roles ; ne pas accorder SELECT pour le masquer |

## Regles de collaboration

- Tous les scripts partagent un schema `APP_OWNER1` dans ORCL. Une seule personne lance le chargement ou la reprise.
- PC2 peut executer des requetes SELECT en `APP_REPORTING`. Pour les mesures necessitant APP_OWNER1 ou des DDL d'index, vous vous donnez un creneau exclusif : PC1 suspend les changements et PC2 utilise une connexion autorisee pendant le test. Ne partagez pas le compte SYS.
- Les fichiers du projet peuvent etre copies sur deux PC ou mis dans un depot Git prive, mais les logs et secrets ne doivent pas etre ajoutes par erreur a un depot public.

## A me communiquer pour continuer ensemble

- Systemes d'exploitation de PC1 et PC2, et Oracle dans OS natif ou VM.
- Sortie `lsnrctl status` (HOST, PORT, Services Summary) sans information sensible.
- Service et IP LAN privee PC1/PC2, sans mots de passe.
- Resultat `Test-NetConnection` depuis PC2.

## Sources techniques

- Oracle 19c Listener: https://docs.oracle.com/en/database/oracle/oracle-database/19/netag/configuring-and-administering-oracle-net-listener.html
- Oracle 19c Easy Connect: https://docs.oracle.com/en/database/oracle/oracle-database/19/netag/configuring-naming-methods.html
- Microsoft Test-NetConnection: https://learn.microsoft.com/powershell/module/nettcpip/test-netconnection
- Microsoft New-NetFirewallRule: https://learn.microsoft.com/powershell/module/netsecurity/new-netfirewallrule
