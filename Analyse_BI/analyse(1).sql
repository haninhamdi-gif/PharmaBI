-- Tache 3 : calcul des KPI et analyses BI, PostgreSQL
-- Executer sur la base dw_pharmaceutique deja alimentee.
BEGIN;
WITH m AS (
 SELECT id_produit,id_temps,AVG(quantite_vendue) OVER (PARTITION BY id_produit ORDER BY id_temps ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moyenne
 FROM public.fait_stock_vente
)
UPDATE public.fait_stock_vente f SET ventes_moyennes=m.moyenne FROM m WHERE f.id_produit=m.id_produit AND f.id_temps=m.id_temps;
UPDATE public.fait_stock_vente f SET stock_securite=f.ventes_moyennes*p.stock_securite_mois, seuil_commande=f.ventes_moyennes*(p.delai_approvisionnement+p.stock_securite_mois), couverture_stock=f.niveau_stock/NULLIF(f.ventes_moyennes,0), cout_stockage=f.niveau_stock*p.cout_stockage_unitaire, chiffre_affaires=f.quantite_vendue*p.prix_unitaire, rupture=CASE WHEN f.niveau_stock=0 THEN 1 ELSE 0 END FROM public.dim_produit p WHERE f.id_produit=p.id_produit;
UPDATE public.fait_stock_vente SET etat_stock=CASE WHEN niveau_stock=0 THEN 'Rupture' WHEN stock_securite IS NULL OR seuil_commande IS NULL THEN 'Indetermine' WHEN niveau_stock<=stock_securite THEN 'Critique' WHEN niveau_stock<=seuil_commande THEN 'A reapprovisionner' ELSE 'Suffisant' END;
COMMIT;
-- Indicateurs globaux
SELECT SUM(quantite_vendue) AS ventes_totales,SUM(chiffre_affaires) AS chiffre_affaires,SUM(cout_stockage) AS cout_total_stockage,SUM(rupture) AS observations_en_rupture,ROUND(AVG(rupture)*100,2) AS taux_rupture FROM public.fait_stock_vente;
-- Etats du stock
SELECT etat_stock,COUNT(*) AS nombre_observations,ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER (),2) AS pourcentage FROM public.fait_stock_vente GROUP BY etat_stock ORDER BY nombre_observations DESC;
-- Top 10 des stocks nuls (departage stable)
SELECT p.nom_produit,SUM(f.rupture) AS nombre_mois_stock_nul FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) GROUP BY p.id_produit,p.nom_produit HAVING SUM(f.rupture)>0 ORDER BY nombre_mois_stock_nul DESC,p.id_produit LIMIT 10;
-- Taux de stock nul par periode
SELECT CASE WHEN t.annee IN (2023,2024) THEN '2023-2024' ELSE '2025' END AS periode,COUNT(*) AS observations,COUNT(*) FILTER(WHERE f.niveau_stock=0) AS stocks_nuls,ROUND(100.0*COUNT(*) FILTER(WHERE f.niveau_stock=0)/NULLIF(COUNT(*),0),2) AS taux FROM public.fait_stock_vente f JOIN public.dim_temps t USING(id_temps) WHERE t.annee BETWEEN 2023 AND 2025 GROUP BY 1 ORDER BY 1;
-- Reapprovisionnement au dernier mois du dataset
SELECT p.nom_produit,f.niveau_stock,f.stock_securite,f.seuil_commande,f.etat_stock FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) WHERE f.id_temps=202512 AND f.etat_stock IN ('Rupture','Critique','A reapprovisionner') ORDER BY f.niveau_stock,p.id_produit;
-- Objectifs annuels : une jointure par produit et annee
WITH v AS (SELECT f.id_produit,t.annee,SUM(f.quantite_vendue) AS total_ventes FROM public.fait_stock_vente f JOIN public.dim_temps t USING(id_temps) GROUP BY f.id_produit,t.annee)
SELECT v.annee,SUM(v.total_ventes) AS ventes_realisees,SUM(o.objectif_unites) AS objectif,ROUND(100.0*SUM(v.total_ventes)/NULLIF(SUM(o.objectif_unites),0),2) AS taux_realisation FROM v JOIN public.fait_objectif o ON v.id_produit=o.id_produit AND o.id_temps=v.annee*100+1 GROUP BY v.annee ORDER BY v.annee;
-- Risque potentiel uniquement : pas de dates de peremption par lot.
SELECT p.nom_produit,f.niveau_stock,f.ventes_moyennes,f.couverture_stock,p.duree_conservation,'Risque potentiel' AS risque FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) WHERE f.id_temps=202512 AND f.niveau_stock>0 AND f.couverture_stock>p.duree_conservation ORDER BY f.couverture_stock DESC;
SELECT COUNT(*) FILTER(WHERE f.niveau_stock>0 AND f.couverture_stock>p.duree_conservation) AS produits_a_risque,COUNT(*) FILTER(WHERE f.niveau_stock>0 AND (f.couverture_stock IS NULL OR p.duree_conservation IS NULL)) AS produits_non_evaluables FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) WHERE f.id_temps=202512;
-- Surstock : seuil experimental de deux fois le seuil de commande.
SELECT p.nom_produit,f.niveau_stock,f.seuil_commande,f.couverture_stock,f.cout_stockage FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) WHERE f.id_temps=202512 AND f.niveau_stock>2*f.seuil_commande ORDER BY f.cout_stockage DESC;
SELECT COUNT(*) AS total_produits,COUNT(*) FILTER(WHERE niveau_stock>2*seuil_commande) AS surstocks,ROUND(100.0*COUNT(*) FILTER(WHERE niveau_stock>2*seuil_commande)/NULLIF(COUNT(*),0),2) AS taux_surstock FROM public.fait_stock_vente WHERE id_temps=202512;
-- Top 10 des couts de stockage
SELECT p.nom_produit,SUM(f.cout_stockage) AS cout_total_stockage FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) GROUP BY p.id_produit,p.nom_produit ORDER BY cout_total_stockage DESC LIMIT 10;
-- Validation : anomalies attendues a zero
SELECT 'KPI obligatoires manquants' AS controle,COUNT(*) AS anomalies FROM public.fait_stock_vente WHERE ventes_moyennes IS NULL OR stock_securite IS NULL OR seuil_commande IS NULL OR cout_stockage IS NULL OR chiffre_affaires IS NULL OR rupture IS NULL OR etat_stock IS NULL
UNION ALL SELECT 'Couverture incoherente',COUNT(*) FROM public.fait_stock_vente WHERE couverture_stock IS DISTINCT FROM ROUND(niveau_stock/NULLIF(ventes_moyennes,0),4)
UNION ALL SELECT 'Rupture incoherente',COUNT(*) FROM public.fait_stock_vente WHERE rupture IS DISTINCT FROM CASE WHEN niveau_stock=0 THEN 1 ELSE 0 END
UNION ALL SELECT 'Etat incoherent',COUNT(*) FROM public.fait_stock_vente WHERE etat_stock IS DISTINCT FROM CASE WHEN niveau_stock=0 THEN 'Rupture' WHEN stock_securite IS NULL OR seuil_commande IS NULL THEN 'Indetermine' WHEN niveau_stock<=stock_securite THEN 'Critique' WHEN niveau_stock<=seuil_commande THEN 'A reapprovisionner' ELSE 'Suffisant' END
UNION ALL SELECT 'KPI negatifs',COUNT(*) FROM public.fait_stock_vente WHERE ventes_moyennes<0 OR stock_securite<0 OR seuil_commande<0 OR couverture_stock<0 OR cout_stockage<0 OR chiffre_affaires<0
UNION ALL SELECT 'Formules logistiques ou financieres incoherentes',COUNT(*) FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) WHERE f.stock_securite IS DISTINCT FROM ROUND(f.ventes_moyennes*p.stock_securite_mois,2) OR f.seuil_commande IS DISTINCT FROM ROUND(f.ventes_moyennes*(p.delai_approvisionnement+p.stock_securite_mois),2) OR f.cout_stockage IS DISTINCT FROM ROUND(f.niveau_stock*p.cout_stockage_unitaire,2) OR f.chiffre_affaires IS DISTINCT FROM ROUND(f.quantite_vendue*p.prix_unitaire,2);
SELECT COUNT(*) AS total_observations,COUNT(ventes_moyennes) AS moyennes,COUNT(stock_securite) AS securite,COUNT(seuil_commande) AS seuils,COUNT(couverture_stock) AS couvertures,COUNT(cout_stockage) AS couts,COUNT(chiffre_affaires) AS revenus,COUNT(rupture) AS ruptures,COUNT(etat_stock) AS etats FROM public.fait_stock_vente;
