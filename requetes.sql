-- FloraDesk - requetes.sql
-- 15 requetes obligatoires du brief + 5 requetes supplementaires.
-- A executer apres schema.sql puis data.sql, une seule fois
-- (la requete 15 modifie les donnees).
-- 1. Les plantes avec le nom de leur categorie, triees par nom de plante
SELECT
  plante.nom AS plante,
  categorie.nom AS categorie
FROM
  plante
  INNER JOIN categorie ON plante.categorie_id = categorie.id
ORDER BY
  plante.nom;

-- 2. Les plantes en stock critique (stock inferieur ou egal au seuil)
SELECT
  nom,
  stock,
  seuil_alerte
FROM
  plante
WHERE
  stock <= seuil_alerte;

-- 3. Le nombre de plantes par categorie, categories vides comprises
SELECT
  categorie.nom AS categorie,
  COUNT(plante.id) AS nombre_plantes
FROM
  categorie
  LEFT JOIN plante ON plante.categorie_id = categorie.id
GROUP BY
  categorie.id,
  categorie.nom;

-- 4. La valeur du stock (prix x stock) par categorie
SELECT
  categorie.nom AS categorie,
  COALESCE(SUM(plante.prix_vente * plante.stock), 0) AS valeur_stock
FROM
  categorie
  LEFT JOIN plante ON plante.categorie_id = categorie.id
GROUP BY
  categorie.id,
  categorie.nom;

-- 5. Les plantes jamais commandees
SELECT
  plante.nom
FROM
  plante
  LEFT JOIN ligne_commande ON ligne_commande.plante_id = plante.id
WHERE
  ligne_commande.plante_id IS NULL;

-- 6. Les clients qui n'ont jamais commande
SELECT
  client.nom,
  client.ville,
  client.email
FROM
  client
  LEFT JOIN commande ON commande.client_id = client.id
WHERE
  commande.id IS NULL;

-- 7. Le detail d'une commande (plantes, quantites, sous-totaux)
SELECT
  plante.nom AS plante,
  ligne_commande.quantite,
  ligne_commande.prix_unitaire,
  ligne_commande.quantite * ligne_commande.prix_unitaire AS sous_total
FROM
  ligne_commande
  INNER JOIN plante ON plante.id = ligne_commande.plante_id
WHERE
  ligne_commande.commande_id = 1;

-- 8. Le total de chaque commande
SELECT
  commande.id AS commande,
  commande.date_commande,
  commande.statut,
  SUM(
    ligne_commande.quantite * ligne_commande.prix_unitaire
  ) AS total
FROM
  commande
  INNER JOIN ligne_commande ON ligne_commande.commande_id = commande.id
GROUP BY
  commande.id,
  commande.date_commande,
  commande.statut
ORDER BY
  commande.id;

-- 9. Le chiffre d'affaires par ville (commandes livrees uniquement)
SELECT
  client.ville,
  SUM(
    ligne_commande.quantite * ligne_commande.prix_unitaire
  ) AS chiffre_affaires
FROM
  client
  INNER JOIN commande ON commande.client_id = client.id
  INNER JOIN ligne_commande ON ligne_commande.commande_id = commande.id
WHERE
  commande.statut = 'livrée'
GROUP BY
  client.ville
ORDER BY
  chiffre_affaires DESC;

-- 10. Les 3 plantes les plus vendues (en quantite)
SELECT
  plante.nom,
  SUM(ligne_commande.quantite) AS quantite_vendue
FROM
  plante
  INNER JOIN ligne_commande ON ligne_commande.plante_id = plante.id
GROUP BY
  plante.id,
  plante.nom
ORDER BY
  quantite_vendue DESC
LIMIT
  3;

-- 11. Le fournisseur le moins cher pour chaque plante
SELECT
  plante.nom AS plante,
  fournisseur.nom AS fournisseur,
  fournisseur_plante.prix_achat
FROM
  plante
  INNER JOIN fournisseur_plante ON fournisseur_plante.plante_id = plante.id
  INNER JOIN fournisseur ON fournisseur.id = fournisseur_plante.fournisseur_id
WHERE
  fournisseur_plante.prix_achat = (
    SELECT
      MIN(fp.prix_achat)
    FROM
      fournisseur_plante fp
    WHERE
      fp.plante_id = plante.id
  )
ORDER BY
  plante.nom;

-- 12. La marge de chaque plante (prix de vente - plus bas prix d'achat)
SELECT
  plante.nom,
  plante.prix_vente,
  MIN(fournisseur_plante.prix_achat) AS prix_achat_min,
  plante.prix_vente - MIN(fournisseur_plante.prix_achat) AS marge
FROM
  plante
  INNER JOIN fournisseur_plante ON fournisseur_plante.plante_id = plante.id
GROUP BY
  plante.id,
  plante.nom,
  plante.prix_vente
ORDER BY
  marge DESC;

-- 13. Le client qui a le plus depense (commandes livrees)
SELECT
  client.nom,
  SUM(
    ligne_commande.quantite * ligne_commande.prix_unitaire
  ) AS total_depense
FROM
  client
  INNER JOIN commande ON commande.client_id = client.id
  INNER JOIN ligne_commande ON ligne_commande.commande_id = commande.id
WHERE
  commande.statut = 'livrée'
GROUP BY
  client.id,
  client.nom
ORDER BY
  total_depense DESC
LIMIT
  1;

-- 14. Vue des plantes en stock critique
CREATE
OR REPLACE VIEW vstockcritique AS
SELECT
  nom,
  stock,
  seuil_alerte
FROM
  plante
WHERE
  stock <= seuil_alerte;

SELECT
  *
FROM
  vstockcritique;

-- 15. Un INSERT, un UPDATE et un DELETE
INSERT INTO
  plante (
    nom,
    prix_vente,
    stock,
    seuil_alerte,
    categorie_id
  )
VALUES
  ('Lavande vraie', 35.00, 20, 5, 1);

UPDATE plante
SET
  stock = stock + 5
WHERE
  nom = 'Monstera deliciosa';

DELETE FROM plante
WHERE
  nom = 'Lavande vraie';

-- Requetes supplementaires (16 a 20)
-- 16. Le nombre de commandes par statut
SELECT
  statut,
  COUNT(*) AS nombre_commandes
FROM
  commande
GROUP BY
  statut;

-- 17. Le prix de vente moyen par categorie
SELECT
  categorie.nom AS categorie,
  AVG(plante.prix_vente) AS prix_moyen
FROM
  categorie
  LEFT JOIN plante ON plante.categorie_id = categorie.id
GROUP BY
  categorie.id,
  categorie.nom;

-- 18. Le nombre de plantes fournies par chaque fournisseur
SELECT
  fournisseur.nom AS fournisseur,
  fournisseur.ville,
  COUNT(fournisseur_plante.plante_id) AS nombre_plantes
FROM
  fournisseur
  LEFT JOIN fournisseur_plante ON fournisseur_plante.fournisseur_id = fournisseur.id
GROUP BY
  fournisseur.id,
  fournisseur.nom,
  fournisseur.ville;

-- 19. Le nombre de clients par ville
SELECT
  ville,
  COUNT(*) AS nombre_clients
FROM
  client
GROUP BY
  ville
ORDER BY
  nombre_clients DESC;

-- 20. Les commandes en attente avec le nom du client
SELECT
  commande.id AS commande,
  commande.date_commande,
  client.nom AS client,
  client.ville
FROM
  commande
  INNER JOIN client ON client.id = commande.client_id
WHERE
  commande.statut = 'en attente'
ORDER BY
  commande.date_commande;
