# Préparation de la publication GitHub

Revue locale du 29 décembre 2026, branche `main`. Aucun accès Oracle, ajout à l’index Git, commit ou push n’a été effectué. Aucune preuve originale n’a été supprimée ou retouchée.

## Sélection proposée

La liste exacte des fichiers à ajouter est [publication-fichiers.txt](publication-fichiers.txt). Elle inclut la présentation, les corrections techniques déjà présentes avant cette revue et les preuves sélectionnées. Les scripts techniques n’ont pas été modifiés pendant cette étape documentaire. Les fichiers déjà suivis et inchangés, notamment les CSV de revalidation et le rapport PDF, restent dans le dépôt sans nouvel ajout.

Les CSV publics hors sessions ont été examinés : ils contiennent des résultats agrégés, codes d’erreur, noms de comptes du laboratoire, chemins relatifs de scripts et empreintes. Aucun motif de secret ou d’adresse privée n’a été détecté dans les CSV sélectionnés. Les anciennes lignes PASS/FAIL sont conservées comme historique : elles ne deviennent pas des validations nouvelles.

Les 18 captures PNG publiques visibles hors dossiers ignorés ont été inspectées. La sélection retient le chargement initial, les comparaisons SQL, les politiques/comptes/rôles, les cinq contrôles T0 et le bilan récent. Les captures T0 montrent des noms de comptes Oracle et des chemins Windows du laboratoire, mais aucun mot de passe visible. Les captures n’ont pas été modifiées.

| Fichiers ou groupe | Décision et motif |
|---|---|
| Fichiers du manifeste | Ajout explicite proposé, sans sélection globale du dépôt |
| CSV de revalidation déjà suivis | Conserver ; les coûts d’insertion restent provisoires |
| Rapport ORCL19 PDF et source déjà suivis | Conserver ; version antérieure signalée dans le README, pas de régénération ni de certification visuelle complète du PDF |
| `preuves/00_reseau/reseau_PASS.PNG` | Hors sélection : ancien bilan partiel |
| `preuves/02_administration/administration_PASS.PNG` | Hors sélection : ancien PASS de collecte |
| `preuves/03_optimisation/optimisation_avant_PASS.PNG` | Hors sélection : le contenu affiche avant NON TESTÉ |
| `preuves/03_optimisation/creation_index_VALID.PNG` | Hors sélection : erreurs SP2 avant l’affichage VALID ; ne prouve pas une exécution complète sans erreur |
| `preuves/04_securite/04_evenements_audi.PNG` | Hors sélection : historique des connexions ; ne valide pas les événements UPDATE/DELETE témoins |
| Sessions, journaux `.log`/`.lst`, dumps, archives temporaires | Exclus ; conserver localement |
| Diagnostics réseau déjà ignorés | Exclus : adresses internes et détails du poste |
| `.env`, clés, wallets, secrets, dossiers privés | Exclus ; jamais forcer leur ajout |

Les fichiers hors sélection restent sur disque. `.gitignore` réduit les ajouts accidentels, mais ne retire pas un fichier déjà suivi de l’historique Git et ne remplace pas cette sélection explicite. Cette revue ne constitue pas un audit exhaustif de tout l’historique Git.

## Vérification et publication manuelles

Depuis la racine, vérifier que la branche est `main` et que l’index ne contient aucun ajout antérieur inattendu :

```powershell
git branch --show-current
git status --short
git diff --cached --name-only
```

Si la dernière commande affiche des fichiers déjà préparés, les examiner avant de poursuivre. Ne pas utiliser `git add .`, `git add -A`, `git add preuves/` ou `git add -f`.

```powershell
python -m unittest discover -s tests -p "test_*.py"
python -m unittest discover -s mesures -p "test_*.py"
git diff --check
git add --pathspec-from-file=docs/publication-fichiers.txt
git diff --cached --check
git diff --cached --stat
git diff --cached
```

Après examen personnel du contenu préparé, les commandes suivantes réalisent le commit et la publication. Elles ne sont pas lancées par l’assistant :

```powershell
git commit -m "Finaliser la documentation et les preuves Oracle 19c"
git remote -v
git push origin main
```

Vérifier que `origin` désigne le dépôt de l’équipe. Si Git refuse le push parce que la branche distante a avancé, ne pas forcer : examiner les différences avant toute intégration.

## Limites à conserver dans le rapport

- Export T0 : 60 secondes ; import : 25 secondes, d’après les captures existantes.
- Volume APP_RESTORE : 825 030 ; la capture utilise NUM_ROWS. Le contrôle exact COUNT(*) reste préparé séparément.
- Contrôles réalisés : zéro contrainte non valide et zéro ligne orpheline.
- Temps proches de zéro : sous résolution ; aucun gain précis déduit.
- Coûts définitifs de l’index et de l’audit à confirmer.
- Incident T1 et RTO/RPO complet : NON TESTÉ.
- PASS décrit un contrôle précis ; administration et reprise sont COLLECTE UNIQUEMENT.
