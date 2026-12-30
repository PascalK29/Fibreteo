# Moov Fibrétéo (Moov Africa Côte d'Ivoire)

Prototype complet de supervision, diagnostic fibre, prévisions réseau et secours Box Virtuelle déployé d'abord sur les 14 communes d'Abidjan et environs, puis extensible à toute la Côte d'Ivoire.

## Architecture du déploiement (gratuit, sans Docker)

- **Base de données PostgreSQL** : **Neon** (plan gratuit permanent, sans carte bancaire).
- **Serveur Backend FastAPI + Dashboard Admin (`/admin`)** : **Render** (Web Service Python gratuit déployé depuis GitHub, HTTPS automatique).
- **Application Client Mobile** : **Flutter** (`mobile/`) connectée directement à l'URL HTTPS de Render.

## Zones couvertes (Prototype Grand Abidjan)

Abobo, Adjamé, Attécoubé, Cocody, Koumassi, Marcory, Plateau, Port-Bouët, Treichville, Yopougon, Anyama, Bingerville, Songon, Grand-Bassam.

---

## Guide de mise en ligne (Render + Neon)

### Étape 1 : Créer la base PostgreSQL gratuite sur Neon (2 minutes)

1. Créer un compte gratuit sur [https://neon.tech](https://neon.tech) (connexion avec GitHub ou e-mail, sans carte bancaire).
2. Cliquer sur **Create Project** :
   - Nom : `moov-fibreteo`
   - Région : **Europe (Frankfurt)** (`eu-central-1`, bonne latence depuis Abidjan).
3. Dans l'écran **Connect to your database**, copier la chaîne **Connection string** (format `postgresql://...sslmode=require`).

*(Pas besoin d'exécuter les fichiers SQL manuellement : le backend crée automatiquement les 10 tables et injecte les 7 jours de données simulées au premier démarrage sur Render.)*

---

### Étape 2 : Mettre le projet sur GitHub

Depuis le dossier `Fibreteo` :

```bash
git init
git add .
git commit -m "Initialisation Moov Fibreteo"
git branch -M main
git remote add origin https://github.com/<VOTRE_COMPTE>/moov-fibreteo.git
git push -u origin main
```

---

### Étape 3 : Déployer le serveur FastAPI + Admin sur Render (3 minutes)

1. Créer un compte gratuit sur [https://render.com](https://render.com) avec votre compte GitHub.
2. Cliquer sur **New +** puis **Blueprint** (Render détecte automatiquement le fichier `render.yaml` à la racine du dépôt).
3. Sélectionner votre dépôt `moov-fibreteo`.
4. Lorsque Render demande la variable **`DATABASE_URL`**, coller l'URL PostgreSQL copiée depuis **Neon**.
5. Cliquer sur **Apply** et attendre la fin du déploiement (~2 à 3 minutes).

Une fois déployé, votre serveur est en ligne avec HTTPS :
- **Interface Admin Moov** : `https://<votre-service>.onrender.com/admin`
- **Documentation API Swagger** : `https://<votre-service>.onrender.com/docs`
- **Vérification santé** : `https://<votre-service>.onrender.com/health`

*(Optionnel : pour éviter la mise en veille Render après 15 min d'inactivité pendant une démonstration, ajoutez un ping gratuit toutes les 10 minutes sur `https://<votre-service>.onrender.com/health` via cron-job.org ou UptimeRobot.)*

---

### Étape 4 : Connecter et lancer l'application Flutter (`mobile/`)

1. Ouvrir [mobile/lib/core/api_config.dart](mobile/lib/core/api_config.dart) et renseigner votre URL Render dans `onlineServerUrl` :
   ```dart
   static const String onlineServerUrl = 'https://<votre-service>.onrender.com/api/v1';
   ```
   *(Ou passer l'URL en ligne de commande avec `--dart-define` sans modifier le fichier.)*

2. Générer les plateformes si besoin et lancer l'application :
   ```bash
   cd mobile
   flutter create . --platforms=android,ios,web
   flutter pub get
   ```
   - **Sur Chrome (Web)** :
     ```bash
     flutter run -d chrome --dart-define=API_BASE_URL=https://<votre-service>.onrender.com/api/v1
     ```
   - **Sur émulateur ou téléphone Android** :
     ```bash
     flutter run --dart-define=API_BASE_URL=https://<votre-service>.onrender.com/api/v1
     ```
   - **Générer un APK installable pour démonstration Android** :
     ```bash
     flutter build apk --release --dart-define=API_BASE_URL=https://<votre-service>.onrender.com/api/v1
     ```

---

## Test local rapide (optionnel, toujours sans Docker)

Vous pouvez aussi lancer le backend sur votre PC en pointant directement vers votre base **Neon** en ligne :

```bash
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy ..\.env.example .env
# Coller votre DATABASE_URL Neon dans backend/.env
uvicorn app.main:app --reload --port 8000
```
