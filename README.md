# TIRAGE 5/90 (hors connexion)

Aucun serveur, aucun compte : les tirages restent sur le téléphone.

## Obtenir l'APK (GitHub, sans installer Flutter)
1. Créer un dépôt et y envoyer tout le dossier, y compris `.github`.
2. Onglet Actions > APK > Run workflow.
3. Télécharger l'artefact `tirage590`, le décompresser et installer l'APK.

En local : `flutter create --platforms=android --org com.tirage590 --project-name tirage590 .` puis `flutter build apk --release`.

## Limites
- Effacer les données ou désinstaller peut supprimer l'historique et permettre un nouveau tirage.
- Avancer la date du téléphone permet de tirer plus tôt.
- APK signé avec la clé de débogage (tests et partage direct, pas le Play Store).
