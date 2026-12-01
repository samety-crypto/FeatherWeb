# 🌐 GTK Browser

Un navigateur web léger, rapide et autonome encapsulé dans un simple script shell (`.sh`), propulsé par **Python 3**, **GTK 3.0** et **WebKitGTK**.

Conçu pour offrir une expérience de navigation épurée et sans installation complexe, il intègre nativement le moteur de recherche rétro/léger **FrogFind** par défaut et permet l'ouverture de fichiers locaux.

---

## ✨ Fonctionnalités principales

* **Tout-en-un (`.sh`)** : Aucun projet lourd à déployer, tout le code Python est exécuté directement via un script Bash (`<< 'PY'`).
* **Interface GTK native** : Intégration fluide avec les environnements de bureau Linux (icône Mint-Y prise en charge).
* **Gestion multi-onglets** : Utilisation de `Gtk.Notebook` avec défilement des onglets et un bouton d'ajout rapide (`+`).
* **Barre de navigation complète** :
  * Boutons Précédent, Suivant et Actualiser.
  * Sélecteur de fichiers locaux (`Fichier`) pour ouvrir vos documents HTML/texte directement.
  * Barre d'adresse intelligente servant à la fois d'URL et de barre de recherche.
* **Moteur de recherche léger** : Configuré par défaut sur [FrogFind](http://frogfind.com) pour une navigation ultra-rapide et sans distraction.

---

## 🛠️ Prérequis

Pour exécuter **GTK Browser**, votre système doit disposer de **Bash**, **Python 3** ainsi que des liaisons **PyGObject**, **GTK 3** et **WebKitGTK**.

### Sur Debian / Ubuntu / Linux Mint :
```bash
sudo apt update
sudo apt install python3 python3-gi gir1.2-gtk-3.0 gir1.2-webkit2-4.0
```

---

## 🚀 Utilisation

1. **Rendre le script exécutable** :
   ```bash
   chmod +x gtk-browser.sh
   ```

2. **Lancer GTK Browser** :
   ```bash
   ./gtk-browser.sh
   ```

---

## 🏗️ Architecture du script

Le fichier `.sh` utilise un *Here Document* (`python3 - << 'PY'`) pour lancer instantanément l'application sans créer de fichiers temporaires. Le cœur repose sur la classe `WebBrowser(Gtk.Window)` structurée en trois zones verticales (`Gtk.Box`) :

1. **Barre d'onglets supérieure (`Gtk.Notebook`)** : Gère les pages ouvertes et l'onglet factice permettant d'en créer de nouveaux.
2. **Barre d'outils et d'adresse** : Regroupe les contrôles de navigation (`b_ret`, `b_sui`, `btn_reload`), le bouton d'importation (`b_fic`) et le champ de saisie (`url_bar`).
3. **Zone d'affichage WebKit** : Conteneur principal où sont rendues les pages web via le moteur `WebKit`.

---

## 📝 Licence

Projet libre d'utilisation et de modification.
