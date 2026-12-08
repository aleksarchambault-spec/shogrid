# Shōgrid mobile

Application Flutter en Dart pour Android et iOS. Deux joueurs se partagent le même écran.

## Lancer le jeu

Dans ce dossier, avec Flutter installé :

```sh
flutter create --platforms=android,ios --org com.shogrid .
flutter analyze lib
flutter run
```

La première commande génère les dossiers de plateforme. Conservez les fichiers sous lib/ et le pubspec.yaml fournis. Un build iOS nécessite macOS et Xcode.

Pour générer un APK de test Android :

```sh
flutter build apk --debug
```

Le fichier est créé sous build/app/outputs/flutter-apk/app-debug.apk.
