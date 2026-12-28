# Reprise du projet en binôme

PC1 héberge ORCL 19c non-CDB. APP_OWNER1 est le schéma actif. Ne pas réinstaller. Utiliser le service orcl sur 1521. PC2 utilise seulement APP_REPORTING une fois les droits validés. Ne pas partager le secret du propriétaire.

| Étape | Responsable | État et contrôle |
|---|---|---|
| Réseau | A+B | Listener READY. PC2 NON TESTÉ |
| Installation | A | Capture des cinq comptages disponible. Contrôle courant NON TESTÉ |
| Administration | A | [Contrôles](admin/ORCL19.md). Quota et profil de APP_OWNER1 NON TESTÉS |
| Optimisation | B avec A | Référence enregistrée. Archiver les plans avant tout changement. Convenir d'une fenêtre exclusive pour l'index |
| Sécurité | A+B | Droits, audit et confidentialité NON TESTÉS |
| Reprise | A | Export et récupération NON TESTÉS. Autorisation préalable |
| Soutenance | A+B | Distinguer résultats observés et protocole restant |

Les preuves sont classées de 00 à 06 sous preuves/. Les journaux bruts restent sur PC1. Ne diffuser que les synthèses vérifiées. Le guide de provisionnement initial est remplacé par les contrôles de l'installation active.
