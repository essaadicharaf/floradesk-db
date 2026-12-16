# FloraDesk — Base de données

## Le projet

Base de données relationnelle **MySQL 8.4** conçue pour la gestion d'une pépinière (**FloraDesk**). Elle permet de structurer le catalogue des plantes par catégorie, de suivre les fournisseurs et leurs prix d'achat, et de gérer les clients ainsi que leurs commandes dans un environnement conteneurisé avec Docker.

## L'ERD

![ERD FloraDesk](docs/erd.png)

## Modèle des tables

Le modèle conceptuel compte 5 entités (`categorie`, `plante`, `fournisseur`, `client`, `commande`) et 4 associations. Le passage aux tables suit trois règles :

1. Chaque entité devient une table ; ses attributs deviennent des colonnes et son identifiant devient la clé primaire.
2. Une association 1-N devient une clé étrangère placée du côté N : `plante.categorie_id` référence `categorie.id`, et `commande.client_id` référence `client.id`.
3. Une association N-N devient une table de liaison dont la clé primaire est composée des deux clés étrangères, et qui porte les attributs de l'association : `fournisseur_plante` porte `prix_achat`, `ligne_commande` porte `quantite` et `prix_unitaire`.

| Table | Clé primaire | Clés étrangères | Colonnes principales |
| --- | --- | --- | --- |
| `categorie` | `id` | — | `nom` (unique) |
| `plante` | `id` | `categorie_id` → `categorie.id` | `nom`, `prix_vente`, `stock`, `seuil_alerte` |
| `fournisseur` | `id` | — | `nom`, `ville`, `telephone` |
| `fournisseur_plante` | (`plante_id`, `fournisseur_id`) | `plante_id` → `plante.id`, `fournisseur_id` → `fournisseur.id` | `prix_achat` |
| `client` | `id` | — | `nom`, `ville`, `telephone`, `email` (unique) |
| `commande` | `id` | `client_id` → `client.id` | `date_commande`, `statut` |
| `ligne_commande` | (`commande_id`, `plante_id`) | `commande_id` → `commande.id`, `plante_id` → `plante.id` | `quantite`, `prix_unitaire` |

### Vérification de la 3FN

- **1FN** : chaque colonne contient une seule valeur. Aucune liste n'est stockée dans une colonne : les fournisseurs d'une plante et les plantes d'une commande vivent dans les tables de liaison, une ligne par couple.
- **2FN** : dans les tables à clé composée, chaque attribut dépend de la clé entière. `prix_achat` dépend du couple (plante, fournisseur) et non de la plante seule ; `quantite` et `prix_unitaire` dépendent du couple (commande, plante) et non de la commande seule.
- **3FN** : aucun attribut ne dépend d'un autre attribut non clé. Le nom de la catégorie n'est pas recopié dans `plante`, la ville du client n'est pas recopiée dans `commande`, et le total d'une commande n'est pas stocké : il se calcule par `SUM(quantite * prix_unitaire)`. Le `prix_unitaire` n'est pas une redondance : c'est le prix au moment de la commande, qui doit rester figé même si `plante.prix_vente` change ensuite.

### Choix de conception

- Les prix sont en `DECIMAL(8,2)` (pas de `FLOAT`, pour éviter les erreurs d'arrondi monétaires) et le téléphone en `VARCHAR(20)` (il peut commencer par `0` ou `+212`).
- `commande.statut` est un `VARCHAR(20)` contraint par `CHECK (statut IN ('en attente', 'livrée', 'annulée'))`, avec `DEFAULT 'en attente'`.
- `plante.categorie_id` est en `ON DELETE RESTRICT` : on ne peut pas supprimer une catégorie qui contient encore des plantes.
- Les clés primaires simples sont des `INT AUTO_INCREMENT` ; les tables de liaison utilisent une clé primaire composée, ce qui empêche le même couple d'apparaître deux fois.

## Structure du dépôt

```text
floradesk-db/
├── docs/
│   └── erd.png              # Diagramme entité-association (ERD)
├── docker-compose.yml       # Configuration MySQL 8.4 et phpMyAdmin
├── schema.sql               # Création des 7 tables et contraintes d'intégrité
├── data.sql                 # Jeu de données initial
├── requetes.sql             # 15 requêtes SQL métier et vue vstockcritique
└── README.md                # Documentation du modèle et guide d'installation
```

## Installer et tester la base

### 1. Démarrer les services Docker

```bash
docker compose up -d
```

### 2. Charger la structure, les données et les requêtes

```bash
docker compose exec db run-sql schema.sql data.sql requetes.sql
```

Pour réinitialiser complètement la base avant de relancer les scripts :

```bash
docker compose exec db reset-db
```

### 3. Accès aux outils

- **Terminal MySQL interactif :** `docker compose exec db sql`
- **phpMyAdmin :** `http://localhost:8080` (Serveur : `db`, Utilisateur : `root`, Mot de passe : `root`)