-- Projet BI pharmaceutique - Partie 2 : Data Warehouse
-- A executer dans dw_pharmaceutique uniquement apres creation des
-- tables public et staging et importation des quatre CSV nettoyes.
-- Les KPI sont reserves a la personne 3.

BEGIN;

-- 1. Dimension Produit
INSERT INTO public.dim_produit (
    id_produit, nom_produit, prix_unitaire, cout_stockage_unitaire,
    duree_conservation, delai_approvisionnement, stock_securite_mois
)
SELECT "ProductID", "Product_name", "Price_PLN_per_unit",
       "Storage_cost_PLN_per_unit_month", "Shelf_life_months",
       "Lead_time_months", "Safety_stock_months"
FROM staging.produits
ON CONFLICT (id_produit) DO NOTHING;

-- 2. Dimension Temps
INSERT INTO public.dim_temps (id_temps, date_mois, mois, trimestre, annee)
SELECT TO_CHAR(d, 'YYYYMM')::INTEGER, d::DATE,
       EXTRACT(MONTH FROM d)::INTEGER,
       EXTRACT(QUARTER FROM d)::INTEGER,
       EXTRACT(YEAR FROM d)::INTEGER
FROM generate_series(TIMESTAMP '2023-01-01', TIMESTAMP '2025-12-01',
                     INTERVAL '1 month') AS t(d)
ON CONFLICT (id_temps) DO NOTHING;

-- 3. Fait Stock et Vente : passage des colonnes mensuelles aux lignes,
-- union des historiques et separation des ventes et des stocks.
WITH donnees_longues AS (
    SELECT v."ProductID" AS id_produit, v."Type" AS type_donnee,
           REPLACE(j.key, '-', '')::INTEGER AS id_temps,
           j.value::INTEGER AS quantite
    FROM staging.ventes_train v
    CROSS JOIN LATERAL jsonb_each_text(to_jsonb(v)) AS j
    WHERE j.key ~ '^[0-9]{4}-[0-9]{2}$'
    UNION ALL
    SELECT v."ProductID", v."Type", REPLACE(j.key, '-', '')::INTEGER,
           j.value::INTEGER
    FROM staging.ventes_test v
    CROSS JOIN LATERAL jsonb_each_text(to_jsonb(v)) AS j
    WHERE j.key ~ '^[0-9]{4}-[0-9]{2}$'
), donnees_finales AS (
    SELECT id_produit, id_temps,
           MAX(quantite) FILTER (WHERE type_donnee = 'Sales') AS quantite_vendue,
           MAX(quantite) FILTER (WHERE type_donnee = 'Inventory_level') AS niveau_stock
    FROM donnees_longues
    GROUP BY id_produit, id_temps
)
INSERT INTO public.fait_stock_vente (id_produit, id_temps, quantite_vendue, niveau_stock)
SELECT id_produit, id_temps, quantite_vendue, niveau_stock
FROM donnees_finales
ON CONFLICT (id_produit, id_temps) DO NOTHING;

-- 4. Fait Objectif : AAAA01 represente l'objectif annuel entier.
INSERT INTO public.fait_objectif (id_produit, id_temps, objectif_unites, objectif_pln)
SELECT "ProductID", 202301, "Plan_2023_units", "Plan_2023_PLN" FROM staging.objectifs
UNION ALL
SELECT "ProductID", 202401, "Plan_2024_units", "Plan_2024_PLN" FROM staging.objectifs
UNION ALL
SELECT "ProductID", 202501, "Plan_2025_units", "Plan_2025_PLN" FROM staging.objectifs
ON CONFLICT (id_produit, id_temps) DO NOTHING;

COMMIT;

-- Controle des volumes attendus : 250, 36, 9000, 750.
SELECT 'dim_produit' AS table_nom, COUNT(*) AS nombre_lignes FROM public.dim_produit
UNION ALL SELECT 'dim_temps', COUNT(*) FROM public.dim_temps
UNION ALL SELECT 'fait_stock_vente', COUNT(*) FROM public.fait_stock_vente
UNION ALL SELECT 'fait_objectif', COUNT(*) FROM public.fait_objectif;
