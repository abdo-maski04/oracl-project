# Checklist de remise / preuves à constituer

Cocher seulement si l'exécution réelle a réussi sur votre instance Oracle.

- [ ] Test `@sql/01_INSTALLER_APPLICATION.sql` sur un schéma vide, sans erreur bloquante.
- [ ] Comptages : 20 000 / 30 / 5 000 / 200 000 / 600 000 (par défaut), CHECK/FK/PK/UNIQUE.
- [ ] Distribution 80/20, saisonnalité, grands clients, 5 % d'annulées analysés.
- [ ] Tablespace, quota, `USER_SEGMENTS` enregistrés.
- [ ] `ROLE_OPERATEUR` : 1 accès accordé et 1 interdit prouvés.
- [ ] `ROLE_REPORTING` : 1 accès accordé et 1 interdit, PII inaccessible.
- [ ] Dump Data Pump T0 réussi / contrôlé avant toute suppression.
- [ ] T1 écritures nouvelles puis DELETE commitée enregistrée.
- [ ] Import dans APP_RESTORE et récupération, intégrité après reprise.
- [ ] RTO (secondes) et RPO (durée + données perdues) réels.
- [ ] R1 (gros + typique), R2 (1 + 12 mois), R3 (3 mois) exécutées.
- [ ] Temps de 5 exécutions et médiane par cas + plans avant/après.
- [ ] Au moins un index composite, une réécriture SQL; `MINUS=0` dans les deux sens.
- [ ] Taille de l'index et coût de 10 000 insertions avec/sans index.
- [ ] Une optimisation non rentable / compromis noté et expliqué.
- [ ] Profil 5 échecs / ORA-28000 avec preuve ou limitation documentée.
- [ ] Audit politiques, traces de suppression et échec LOGON, coût des traces.
- [ ] Injection de test retourne 20k clients en vulnérable, 0 en version liée.
- [ ] Compte APP_OWNER1 schema-only (si autorisé) ou raison de non-application.
- [ ] Dépôt final sans mot de passe, sans données personnelles, sans dump volumineux.
- [ ] Rapport 6-10 pages sans inventer de mesures; noms des deux membres.
- [ ] Soutenance 10 min, puis réponses chacun sur sa partie et celle de l'autre.
