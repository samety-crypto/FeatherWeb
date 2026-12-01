# 🌐 Minimalist GTK Web Browser

Un navigateur web léger, rapide et minimaliste développé en **Python 3** avec **GTK 3.0** et **WebKitGTK**. 

Conçu pour offrir une expérience de navigation épurée, il intègre nativement le moteur de recherche rétro/léger **FrogFind** par défaut et permet l'ouverture de fichiers locaux.

---

## ✨ Fonctionnalités principales

* **Interface GTK native** : Intégration fluide avec les environnements de bureau Linux (icône Mint-Y supportée).
* **Gestion multi-onglets** : Utilisation de `Gtk.Notebook` avec défilement des onglets et un bouton d'ajout rapide (`+`).
* **Barre de navigation complète** :
  * Boutons Précédent, Suivant et Actualiser.
  * Sélecteur de fichiers locaux (`Fichier`) pour ouvrir des documents HTML/texte directement.
  * Barre d'adresse intelligente servant à la fois d'URL et de barre de recherche.
* **Moteur de recherche léger** : Configuré par défaut sur [FrogFind](http://frogfind.com) pour une navigation ultra-rapide et sans distraction.
* **Support CSS personnalisé** : Architecture prévue pour l'injection de feuilles de style (`css_os_uri`).

---

## 🛠️ Prérequis

Pour exécuter ce navigateur, vous devez disposer de Python 3 ainsi que des bibliothèques système **PyGObject**, **GTK 3** et **WebKitGTK**.

### Sur Debian / Ubuntu / Linux Mint :
```bash
sudo apt update
sudo apt install python3 python3-gi gir1.2-gtk-3.0 gir1.2-webkit2-4.0
```

---

## 🚀 Installation et Lancement

1. **Rendre le script exécutable** :
   ```bash
   chmod +x navigateur.py
   ```
   *(ou `.sh` si vous utilisez le lanceur `#!/bin/bash` avec heredoc Python).*

2. **Lancer le navigateur** :
   ```bash
   ./navigateur.py
   ```

---

## 🏗️ Architecture du code

Le script repose sur la classe principale `WebBrowser(Gtk.Window)` structurée en trois zones verticales (`Gtk.Box`) :

1. **Barre d'onglets supérieure (`Gtk.Notebook`)** : Gère l'affichage des pages ouvertes et l'onglet factice permettant d'en créer de nouveaux.
2. **Barre d'outils et d'adresse** : Regroupe les contrôles de navigation (`b_ret`, `b_sui`, `btn_reload`), le bouton d'importation de fichier (`b_fic`) et le champ de saisie (`url_bar`).
3. **Zone d'affichage WebKit** : Conteneur principal où sont rendues les pages web via le moteur `WebKit`.

---

## 📝 Licence

Projet libre d'utilisation et de modification.
