# Soutenance de 10 minutes

| Temps | Qui | Démonstration |
|---|---|---|
| 0:00–1:00 | A | Poser la question métier et distinguer APP_OWNER1 du compte historique |
| 1:00–2:00 | A | Montrer la capture des 825 030 lignes et expliquer la moyenne de trois lignes |
| 2:00–3:00 | A | Distinguer taille du fichier, libre et quota. Indiquer le statut de PC2 |
| 3:00–4:30 | B | Lancer python mesures/analyser.py. Expliquer chauffe, moyenne et médiane |
| 4:30–6:00 | B | Comparer 331 et 774 ms. Expliquer le top 20 et les deux MINUS. Montrer uniquement les plans réellement conservés |
| 6:00–7:00 | B | Discuter le surcoût des 10 000 insertions. Ne pas conclure sans les deux séries |
| 7:00–8:00 | A | Présenter les vues, la liaison et les limites du test des rôles |
| 8:00–9:15 | A | Décrire SCN, témoins, restauration isolée et horodatages. Aucune simulation en direct |
| 9:15–10:00 | A+B | Séparer les éléments prouvés des essais NON TESTÉS et conclure |

## Questions croisées
- Pourquoi 4 lignes peuvent-elles coûter plus que 20 ? La sortie ne mesure ni les lectures en amont ni le tri. Vérifier les plans.
- Pourquoi le quota ne garantit-il rien ? Il plafonne les allocations sans réserver les blocs.
- Pourquoi deux MINUS ? Chaque sens recherche les lignes absentes de l’autre ensemble. Vérifier aussi la multiplicité et l’ordre.
- Pourquoi un export terminé ne suffit-il pas ? La preuve de reprise demande un import, une comparaison et une vérification du service.

## Démonstration hors ligne

Préparer le PDF et le CSV localement. La commande python mesures/analyser.py recalcule les 25 points sans toucher à la base. Montrer .\\Oracle.cmd bilan pour expliquer les essais restant à mener. Ouvrir les CSV comparatifs uniquement lorsqu’une campagne valide les a produits. Ne pas lancer de DDL pendant la démonstration.
