# Organisation à deux pour finir en une nuit

**Personne A** (1er PC) : provisionnement/diagnostic, schéma `01_schema.sql`, chargement `02_chargement.sql`, `04_verifications.sql`, rôles/profils `admin/01...`, sauvegarde/restauration `backup/...`. Préparer captures/logs.

**Personne B** (2e PC) : lectures métiers `sql/03_requetes.sql`, vues et injection `sql/05...07...`, protocoles avant/après `mesures/...`, index composite/réécriture, audits `admin/02...09...`, rapport et tableaux de mesures.

**Ensemble** : vérifier que les cinq tables existent, décider des droits administrateur disponibles, confirmer export T0 avant la suppression, comparer les résultats SQL, revue du rapport et démonstration. Point de coordination toutes les 45 minutes, aucun partage de mot de passe par messages ou dépôt.

## Premier démarrage en 10 minutes

1. A : se connecter sur la PDB de test, lancer `sql/00_diagnostic.sql` et relever le nom de la base, privilèges et quotas.
2. B : lire R1/R2/R3 dans `sql/03_requetes.sql` et préparer `mesures/01_plans_reference.sql`.
3. A : lancer `@sql/01_INSTALLER_APPLICATION.sql` dans le schéma **vide**. Si erreur, conserver code ORA exact et corriger avant de continuer.
4. B : lancer plans et mesures référence avant tout index candidat.
5. Les deux : exécuter `@sql/02_INSTALLER_FONCTIONS.sql`, puis confirmer les droits, activer les politiques d’audit avant le scénario d’incident et vérifier le plan de restauration.

**Priorisation du barème** : 6 pts optimisation (30 %), 3 pts données, 3 pts stockage/droits, 3 pts reprise, 3 pts sécurité, 2 pts livrables. Même si la nuit est courte, ne remplissez pas les mesures avec des nombres fictifs.
