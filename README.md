# Freeform 📸✨

> **Libérez la puissance de votre écran.** 
> Extrayez n'importe quel texte de n'importe quelle application en un seul geste, avec une précision chirurgicale.

---

## 🚀 Le Concept Freeform

**Freeform** est une application Android révolutionnaire conçue pour transformer la façon dont vous interagissez avec le contenu visuel sur votre smartphone. 

Contrairement aux outils de capture d'écran classiques qui traitent l'image comme un bloc figé, Freeform introduit une **surcouche intelligente (Overlay)** qui flotte au-dessus de tout votre système. Que vous soyez sur Instagram, dans une vidéo YouTube ou sur un document protégé, Freeform vous permet de sélectionner une zone précise pour en extraire instantanément le texte grâce à un moteur **OCR On-Device** ultra-performant.

---

## 🔥 Pourquoi Freeform ?

*   **Extraction Instantanée** : Ne perdez plus de temps à retaper manuellement des numéros, des adresses ou des notes.
*   **Zéro Limite** : Fonctionne au-dessus de n'importe quelle application tierce grâce à la permission `SYSTEM_ALERT_WINDOW`.
*   **Totalement Privé** : Le traitement OCR (Reconnaissance Optique de Caractères) s'effectue localement sur votre appareil via **Google ML Kit**. Vos données ne quittent jamais votre téléphone.
*   **Historique Intelligent** : Toutes vos captures et extractions sont sauvegardées localement pour une consultation ultérieure.
*   **Mode "Amoled" Deep Dark** : Une interface moderne, minimaliste et économe en batterie.

---

## 🛠️ Fonctionnalités Clés

1.  **Barre d'Outils Flottante** : Une interface compacte et déplaçable (drag & drop) pour un accès rapide.
2.  **Modes de Sélection Flexibles** :
    *   **Rectangle** : Capturez une zone rectangulaire précise.
    *   **Plein Écran** : Capturez tout ce qui est visible d'un seul clic.
    *   **Libre (WIP)** : Dessinez votre zone de sélection à la main levée.
3.  **Moteur OCR ML Kit** : Détection de texte haute précision avec support multilingue.
4.  **Gestion de l'Historique** : Copiez, partagez ou supprimez vos anciennes captures en un clin d'œil.
5.  **Mode Privé** : Désactivez l'enregistrement dans l'historique pour les sessions sensibles.

---

## 🏗️ Stack Technique

*   **Framework** : [Flutter](https://flutter.dev) (Dart)
*   **État (State Management)** : [Riverpod](https://riverpod.dev)
*   **Native Android** : Kotlin (Overlay WindowManager, Foreground Services, MediaProjection API)
*   **Intelligence Artificielle** : [Google ML Kit Text Recognition](https://developers.google.com/ml-kit/vision/text-recognition)
*   **Persistance** : [Drift (SQLite)](https://drift.simonbinder.eu/)

---

## ⚙️ Installation & Pré-requis

### Pré-requis Android
*   **Android API 26+** (Android 8.0 Oreo minimum)
*   **Permissions nécessaires** : 
    *   `Affichage par-dessus les autres applications` (Overlay)
    *   `Enregistrement de l'écran` (MediaProjection)

### Build du projet
```bash
# Télécharger les dépendances
flutter pub get

# Lancer l'application (mode Debug)
flutter run
```

---

## 🌟 Vision Version 2.0 (Futur)
- [ ] Support du dessin libre (Freeform selection).
- [ ] Traduction instantanée du texte extrait.
- [ ] Enregistrement vidéo de zone (Screen recording partial).
- [ ] Export direct vers Notion/Google Keep.

---

*Développé avec ❤️ pour une productivité sans limites.*
