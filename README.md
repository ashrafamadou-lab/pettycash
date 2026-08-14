# Novarea — Petite Caisse Usine (PWA)

Application web de gestion de la **petite caisse (brouillard de caisse)** de l'usine **Novarea Textiles Benin**.
Elle remplace progressivement le fichier Excel de suivi de caisse : saisie des entrées/sorties, calcul automatique du solde, rapports mensuels, export et import Excel, contrôle des justificatifs.

Interface premium **« Liquid Glass »** aux couleurs Novarea, **bilingue Français / Anglais** (bouton FR/EN dans l'en-tête, choix mémorisé), **responsive** (ordinateur / tablette / téléphone) et **installable en PWA** (fonctionne hors-ligne).

---

## 1. Démarrage rapide

L'application est **autonome** (un seul dossier, aucune installation, aucune base de données serveur). Les données sont stockées **localement** dans le navigateur/appareil.

### Comptes de démonstration
| Rôle | Identifiant | Mot de passe |
|------|-------------|--------------|
| Administrateur | `admin` | `admin123` |
| Caissier | `caissier` | `caisse123` |

> ⚠️ **Changez ces mots de passe** dans *Paramètres → Utilisateurs* avant une utilisation réelle.

### Ouvrir l'application
Trois options :

**A. Double-clic (le plus simple)**
Ouvrez `index.html` dans un navigateur moderne (Chrome, Edge, Safari).
*Note :* en mode `file://`, l'app fonctionne, mais l'installation PWA et le service worker (mode hors-ligne) nécessitent d'être servis via `http(s)://` (option B ou C).

**B. Serveur local Windows (inclus, sans rien installer)**
Double-cliquez sur `serve.ps1` (ou, dans PowerShell) :
```powershell
powershell -ExecutionPolicy Bypass -File serve.ps1 -Port 5599
```
Puis ouvrez **http://localhost:5599/** dans le navigateur.

**C. Hébergement (recommandé pour l'usine)**
Déposez le contenu du dossier sur n'importe quel hébergement statique **HTTPS** (voir §6). L'app devient installable comme une application (icône sur le bureau / l'écran d'accueil).

---

## 2. Fonctionnalités

- **Bilingue FR / EN** : bouton **FR / EN** dans l'en-tête (et sur l'écran de connexion). Toute l'interface, les tableaux, les messages et **les rapports Excel exportés** suivent la langue choisie. Le choix est mémorisé sur l'appareil. *(Les noms des catégories et les données saisies restent tels qu'enregistrés.)*
- **Tableau de bord** : solde actuel, solde d'ouverture, total entrées/sorties, nombre d'opérations, dépenses du jour/du mois, principales catégories, dernières opérations, graphiques (évolution + répartition par catégorie), filtres (période, mois, catégorie, bénéficiaire, type).
- **Nouvelle opération** : formulaire complet, numéro automatique, calcul du solde en direct, alerte si la sortie dépasse le solde.
- **Registre** : tableau trié/filtré/paginé, recherche, consultation, modification (selon droits), impression d'un reçu, pièce justificative.
- **Rapports & Export Excel** : rapport mensuel ou global, structure identique au brouillard (11 colonnes) **+ colonne « Statut du justificatif »**, logo, période, responsable, soldes et totaux, lignes sans facture surlignées.
- **Import Excel** : importe l'ancien fichier Novarea (détection automatique des colonnes et des dates), aperçu avant validation avec **totaux (Entrées / Sorties / Solde)**, détection d'erreurs et de doublons. Les **entrées / réapprovisionnements / soldes d'ouverture sans bénéficiaire** sont bien importés, et les **lignes de total** en bas du fichier sont ignorées. Une option **« Remplacer les opérations existantes »** (cochée par défaut si des données sont déjà présentes) évite de mélanger le fichier importé avec d'anciennes données — c'est ce qui garantit un solde identique au fichier.
- **Périodes** : solde d'ouverture calculé automatiquement (report du mois précédent), clôture / réouverture d'un mois.
- **Paramètres** : gestion des catégories (ajout / renommage / activation), gestion des utilisateurs, sauvegarde/restauration JSON.

### Contrôle des dépenses sans numéro de facture
Pour toute **Sortie** sans « N° de facture / reçu » :
- la ligne est **surlignée en orange** dans le registre et un badge **« Justificatif manquant »** s'affiche ;
- une **alerte** apparaît à l'enregistrement (sans bloquer) ;
- un **« Motif de l'absence de facture »** est **obligatoire** (vendeur informel, transport, péage, urgence, reçu en attente, autre) ;
- le tableau de bord affiche le **nombre et le montant total** de ces dépenses, avec un filtre dédié ;
- l'export Excel **surligne** ces lignes et renseigne la colonne **« Statut du justificatif »** : *Conforme*, *Numéro de facture manquant*, *Pièce justificative manquante*.

Les **réapprovisionnements** et autres **entrées de fonds** sont exemptés de ce contrôle.

---

## 3. Rôles

| Action | Administrateur | Caissier |
|---|:---:|:---:|
| Consulter tableau de bord / opérations | ✅ | ✅ |
| Enregistrer une opération | ✅ | ✅ |
| Exporter les rapports | ✅ | ✅ |
| Modifier une opération | ✅ | ✅ (sauf période clôturée) |
| Supprimer une opération | ✅ | ❌ |
| Gérer les catégories | ✅ | ❌ |
| Définir le solde initial | ✅ | ❌ |
| Clôturer / rouvrir une période | ✅ | ❌ |
| Gérer les utilisateurs | ✅ | ❌ |
| Importer des données | ✅ | ✅ |

---

## 4. Structure des données (stockage local)

Stockage `localStorage` (données) + `IndexedDB` (pièces justificatives : photos/PDF).

| Clé | Contenu |
|---|---|
| `ntb_operations` | Opérations (voir champs ci-dessous) |
| `ntb_categories` | `{ id, nom, actif }` |
| `ntb_periods` | `{ mois: "AAAA-MM", cloturee: bool }` |
| `ntb_users` | `{ id, nom, login, pass, role }` |
| `ntb_settings` | `{ soldeInitial, responsable, devise }` |
| `ntb_session` | Session connectée |
| *(IndexedDB `ntb_pieces`)* | Pièces justificatives, clé = id de l'opération |

**Champs d'une opération**
`id, num, type ("entree"/"sortie"), montant, categorieNom, dateDecaissement, dateFacture, numFacture, beneficiaire, description, motifSansFacture, commentaire, aPiece, pieceName, moisLabel, statutJustificatif, saisiPar, createdAt, updatedAt, updatedBy`

**Règle de solde** : `Solde après opération = solde précédent + Entrée − Sortie`, calculé automatiquement dans l'ordre du registre (colonne N°). Les soldes ne sont jamais saisis manuellement.

---

## 5. Colonnes de l'export Excel
1. N° — 2. Mois — 3. Date d'émission facture — 4. Date de décaissement/réception — 5. N° Facture — 6. Bénéficiaire — 7. Description — 8. Catégorie — 9. Entrée — 10. Sortie — 11. Solde — **12. Statut du justificatif**.
En-tête : logo Novarea, titre « Rapport de petite caisse – Usine », période, responsable, solde d'ouverture, total entrées, total sorties, solde de clôture, date d'exportation. Montants au format FCFA.

---

## 6. Déploiement

Le dossier est **100 % statique** : aucun backend requis.

**Option gratuite recommandée — hébergement statique HTTPS**
1. Créez un dépôt / projet sur Netlify, Vercel, Cloudflare Pages ou GitHub Pages.
2. Déposez **tout le contenu** du dossier `petite_caisse_pwa/` à la racine.
3. Ouvrez l'URL HTTPS fournie → l'app propose « Installer ».

**Option réseau local usine**
Servez le dossier depuis un poste (via `serve.ps1`, IIS, ou tout serveur web) et accédez-y depuis les autres postes/tablettes du réseau.

> Les données étant **locales à chaque appareil/navigateur**, utilisez la **Sauvegarde JSON** (Paramètres) pour transférer les données entre postes, et l'**export Excel** pour les rapports. *(Une évolution multi-postes avec base partagée — ex. Supabase — pourra être ajoutée ultérieurement sans changer l'interface.)*

---

## 6 bis. Mode multi-postes temps réel (Supabase) — optionnel

Par défaut l'application est en **mode local** (données dans le navigateur de chaque appareil). Pour que **plusieurs postes partagent la même caisse en temps réel**, activez le **mode cloud** avec Supabase (offre gratuite). Aucune modification du code n'est nécessaire — seulement de la configuration.

### Étape 1 — Créer le projet Supabase
1. Créez un compte sur **https://supabase.com** → **New project** (choisissez une région proche, ex. *West EU*). Notez le mot de passe de la base.
2. Ouvrez **SQL Editor → New query**, collez tout le contenu du fichier **`supabase-schema.sql`** (fourni), puis **Run**. Cela crée les tables, la sécurité (RLS), le temps réel et le stockage des pièces.

### Étape 2 — Créer les comptes utilisateurs
1. **Authentication → Users → Add user** : créez un compte (email + mot de passe) pour chaque personne (caissier, admin).
   *(Astuce : désactivez « Confirm email » dans Authentication → Providers → Email si vous voulez des comptes actifs immédiatement.)*
2. Pour désigner l'administrateur, dans **SQL Editor** exécutez :
   ```sql
   update public.profiles set role='admin' where email='VOTRE_EMAIL';
   ```
   (les autres restent « caissier » par défaut).

### Étape 3 — Connecter l'application
1. Dans Supabase : **Project Settings → API**. Copiez :
   - **Project URL**
   - la clé **anon public**
2. Ouvrez le fichier **`assets/supabase-config.js`** et renseignez ces deux valeurs :
   ```js
   window.SUPABASE_URL      = "https://xxxxxxxx.supabase.co";
   window.SUPABASE_ANON_KEY = "eyJhbGciOi...";   // clé anon public
   ```
3. Redéployez sur Netlify (glissez le dossier/zip mis à jour). L'écran de connexion demande alors **email + mot de passe** (Supabase), un badge **☁** apparaît dans l'en-tête, et **toute saisie se synchronise en direct sur tous les postes**.

> Pour **revenir au mode local**, laissez les deux valeurs vides.

**En mode cloud :**
- Les **comptes** se gèrent dans le tableau de bord Supabase (plus dans l'écran Paramètres).
- Les **pièces justificatives** (photos/PDF) sont stockées dans Supabase Storage (privé) et visibles depuis tous les postes.
- La **sécurité** : lecture/écriture réservées aux utilisateurs connectés ; suppression d'opérations et modification du solde initial réservées aux **admins** (via les règles RLS).
- La clé « anon public » est **conçue pour être publique** (elle ne donne accès qu'à travers les règles RLS) — pas de secret exposé.

---

## 7. Contenu du dossier
```
petite_caisse_pwa/
├─ index.html                ← l'application complète (interface + logique)
├─ manifest.json             ← manifeste PWA
├─ service-worker.js         ← cache hors-ligne
├─ serve.ps1                 ← serveur local Windows (test/déploiement réseau)
├─ netlify.toml              ← configuration de déploiement Netlify
├─ supabase-schema.sql       ← schéma de la base (à exécuter dans Supabase) — mode cloud
├─ icon-192.png / icon-512.png / icon-maskable-512.png / apple-touch-icon.png
├─ assets/
│  ├─ brand-data.js          ← logo Novarea encodé (affichage + export Excel)
│  ├─ supabase-config.js     ← URL + clé Supabase (vide = mode local)
│  ├─ logo-novarea.png
│  └─ emblem.png
└─ README.md
```

---

## 8. Sauvegarde & bonnes pratiques
- **Exportez une sauvegarde JSON** régulièrement (Paramètres → Données).
- **Clôturez chaque mois** une fois validé, pour éviter les modifications accidentelles.
- **Changez les mots de passe** de démonstration.
- Générez le **rapport Excel mensuel** pour l'archivage et la comptabilité.

---
*Novarea Textiles Benin — Petite Caisse Usine · v1.0*
