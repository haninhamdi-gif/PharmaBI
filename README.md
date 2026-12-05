# PharmaBI — Gestion des stocks pharmaceutiques

## 1. Présentation du projet

PharmaBI est une solution Business Intelligence dédiée au suivi des
stocks pharmaceutiques, à la prévention des ruptures de médicaments
et à l'optimisation des coûts de stockage.

Ce projet permet de transformer les données historiques de ventes
et de stocks en informations décisionnelles afin d'améliorer
la gestion des approvisionnements.

## 2. Problématique

Comment exploiter les données historiques de ventes et de stocks
afin d'anticiper les risques de rupture de médicaments, d'optimiser
les coûts de stockage et d'améliorer les décisions
d'approvisionnement ?

## 3. Objectifs

- Centraliser les données pharmaceutiques.
- Suivre les niveaux de stock.
- Identifier les produits critiques.
- Anticiper les besoins de réapprovisionnement.
- Analyser les performances commerciales.
- Identifier les surstocks.
- Détecter les risques potentiels de péremption.
- Faciliter la prise de décision.

## 4. Technologies utilisées

| Technologie | Utilisation |
|---|---|
| LibreOffice Calc | Exploration des données |
| KNIME | Nettoyage et préparation des données |
| PostgreSQL | Data Warehouse |
| pgAdmin | Administration et modélisation |
| SQL | Transformation et calcul des KPIs |
| Metabase | Tableaux de bord décisionnels |
| Python | Développement de l'application |
| Gradio | Interface web interactive |
| Pandas | Traitement des données |
| Plotly | Visualisation interactive |

## 5. Architecture de la solution

```text
Fichiers CSV
     |
     v
KNIME - Préparation des données
     |
     v
PostgreSQL - Staging et Data Warehouse
     |
     v
SQL - Transformation et calcul des KPIs
     |
     +----------------------+
     |                      |
     v                      v
 Metabase             Python / Gradio
     |                      |
     +----------------------+
                |
                v
         Aide à la décision
```

## 6. Structure du projet

```text
PharmaBI/
|
|-- README.md
|-- requirements.txt
|-- .gitignore
|
|-- 01_Data_Preparation/
|   |-- 01_Preparation_Donnees.knwf
|   |-- financial_plan_clean.csv
|   |-- products_parameters_clean.csv
|   |-- sales_test_clean.csv
|   |-- sales_train_clean.csv
|
|-- 02_Data_Warehouse/
|   |-- Modele_Dimensionnel.pgerd
|   |-- transformation.sql
|   |-- dw_pharmaceutique_analyse.backup
|
|-- 03_Analyse_BI/
|   |-- tache3_analyse_bi.sql
|
|-- 04_Reporting/
|   |-- Dashboard_Metabase.pdf
|   |-- app.py
|
|-- 05_Documentation/
|   |-- Presentation_PharmaBI.pdf
|   |-- Preparation_des_donnees.pdf
```

## 7. Présentation du dataset

Le projet repose sur quatre fichiers CSV contenant des données
de ventes, de stocks, de paramètres produits et d'objectifs
commerciaux.

| Fichier | Lignes | Colonnes |
|---|---:|---:|
| Sales Train | 500 | 27 |
| Sales Test | 500 | 15 |
| Products Parameters | 250 | 7 |
| Financial Plan | 250 | 9 |
| Total | 1500 | - |

Caractéristiques :

- 250 produits pharmaceutiques.
- 36 mois d'observation.
- Période : janvier 2023 à décembre 2025.
- 9000 observations produit-mois.
- 750 objectifs annuels attendus.

Source du dataset :

https://github.com/KacperJarosik/Warehouse-Cost-Optimization-Pharmaceutical-Company

## 8. Préparation des données

La préparation des données est réalisée avec KNIME.

Les principales opérations sont :

- Importation des fichiers CSV.
- Vérification des valeurs manquantes.
- Détection des doublons.
- Nettoyage des données.
- Exportation des fichiers nettoyés.

## 9. Modélisation du Data Warehouse

Le Data Warehouse repose sur un modèle dimensionnel
en constellation.

### Tables de dimensions

- dim_produit
- dim_temps

### Tables de faits

- fait_stock_vente
- fait_objectif

La table fait_stock_vente possède une granularité mensuelle,
tandis que la table fait_objectif contient les objectifs annuels.

Les transformations SQL permettent de convertir les colonnes
mensuelles des fichiers sources en observations produit-mois.

## 10. Indicateurs clés de performance

Les indicateurs calculés sont :

- Ventes mensuelles moyennes.
- Stock de sécurité.
- Seuil de réapprovisionnement.
- Couverture du stock.
- Coût de stockage.
- Chiffre d'affaires estimé.
- Indicateur de rupture.
- État du stock.

### Règles métier

Stock de sécurité :

Ventes moyennes x Nombre de mois de sécurité

Seuil de commande :

Stock de sécurité + Ventes moyennes x Délai d'approvisionnement

Couverture du stock :

Stock disponible / Ventes mensuelles moyennes

Les ventes moyennes sont calculées sur une fenêtre mobile
de trois mois, ou sur les mois disponibles en début de période.

Un surstock est identifié lorsque le stock disponible dépasse
deux fois le seuil de commande.

Un risque potentiel de péremption est identifié lorsque la
couverture du stock dépasse la durée de conservation du produit.

## 11. Principaux résultats

| Indicateur | Résultat |
|---|---:|
| Produits pharmaceutiques | 250 |
| Observations produit-mois | 9000 |
| Unités vendues | 820 179 |
| Chiffre d'affaires estimé | 30,64 M PLN |
| Coûts de stockage estimés | 2,21 M PLN |
| Observations avec stock nul | 182 |
| Taux de stock nul | 2,02 % |
| Observations à surveiller | 54,10 % |
| Réalisation des objectifs | 106,43 % |

### Situation en décembre 2025

| Indicateur | Résultat |
|---|---:|
| Produits nécessitant une attention | 109 |
| Produits en surstock | 43 |
| Taux de surstock | 17,20 % |
| Risques potentiels de péremption | 3 |

## 12. Reporting avec Metabase

Le tableau de bord PharmaBI couvre trois axes d'analyse :

### Suivi des stocks et prévention des ruptures

- Répartition des états du stock.
- Évolution mensuelle des stocks.
- Évolution des ruptures.
- Produits critiques.
- Alertes de réapprovisionnement.

### Performance commerciale

- Nombre d'unités vendues.
- Chiffre d'affaires estimé.
- Comparaison des ventes et objectifs.
- Évolution des ventes.

### Optimisation des coûts

- Coûts de stockage.
- Identification des surstocks.
- Risques potentiels de péremption.
- Évolution mensuelle des coûts.

Un export PDF du tableau de bord est disponible dans
le dossier 04_Reporting.

## 13. Application web PharmaBI

Une interface web complémentaire a été développée avec
Python et Gradio.

Fonctionnalités :

- Connexion directe à PostgreSQL.
- Filtres par année et produit.
- Indicateurs dynamiques.
- Graphiques interactifs avec Plotly.
- Tableaux d'alertes.
- Trois onglets d'analyse : stocks, ventes et coûts.

## 14. Installation et exécution

### Prérequis

Installer les logiciels suivants :

- KNIME Analytics Platform
- PostgreSQL
- pgAdmin
- Java compatible avec Metabase
- Metabase Open Source
- Python

### Étape 1 : Restaurer le Data Warehouse

1. Ouvrir pgAdmin.
2. Créer une base nommée dw_pharmaceutique.
3. Faire un clic droit sur la base.
4. Sélectionner Restore.
5. Sélectionner le fichier :

   02_Data_Warehouse/dw_pharmaceutique_analyse.backup

6. Lancer la restauration.

La sauvegarde enrichie est destinée à fournir le Data Warehouse
avec les KPIs déjà calculés.

### Étape 2 : Requêtes SQL

Le fichier transformation.sql documente les transformations
et l'alimentation du Data Warehouse.

Son exécution nécessite la création préalable des tables
et l'importation des CSV dans le schéma staging.

Le fichier tache3_analyse_bi.sql contient les calculs des KPIs,
les analyses métier et les contrôles de validation.

Il peut être exécuté sur le Data Warehouse déjà alimenté.

### Étape 3 : Lancer Metabase

Télécharger Metabase :

https://www.metabase.com/start/oss/jar

Exécuter depuis le dossier contenant metabase.jar :

```bash
java -jar metabase.jar
```

Ouvrir dans le navigateur :

http://localhost:3000

Configurer la connexion PostgreSQL :

| Paramètre | Valeur |
|---|---|
| Host | localhost |
| Port | 5433 |
| Database | dw_pharmaceutique |
| Username | postgres |
| Password | Mot de passe PostgreSQL local |

Adapter le port selon la configuration de PostgreSQL.

Le PDF fourni documente les visualisations réalisées.
Il ne constitue pas une sauvegarde interactive de Metabase.

### Étape 4 : Installer les dépendances Python

Depuis le dossier principal PharmaBI, exécuter :

```bash
pip install -r requirements.txt
```

### Étape 5 : Lancer l'application Gradio

```bash
python 04_Reporting/app.py
```

Sous Windows, il est également possible d'utiliser :

```cmd
py 04_Reporting/app.py
```

Saisir le mot de passe PostgreSQL demandé dans le terminal.

Ouvrir l'application :

http://127.0.0.1:7860

Si nécessaire, adapter le port, le nom de la base et
l'utilisateur PostgreSQL dans le fichier app.py.

Aucun mot de passe ne doit être publié sur GitHub.

## 15. Avantages de la solution

- Centralisation des données.
- Identification des situations critiques.
- Aide à la décision.
- Meilleure visibilité sur les stocks.
- Identification des possibilités de réduction des coûts.
- Automatisation des calculs.
- Utilisation de technologies gratuites et open source.

## 16. Limites

- Données historiques limitées à la période 2023-2025.
- Données disponibles à une fréquence mensuelle.
- Absence de dates réelles de péremption par lot.
- Absence de modèle prédictif avancé.
- Dépendance à la qualité des données sources.
- Absence de validation des bénéfices en exploitation réelle.

Les indicateurs de rupture correspondent à des observations
mensuelles avec stock nul et non à une durée exacte de rupture.

Les risques de péremption sont des estimations fondées sur
des règles métier.

## 17. Perspectives

- Prévision de la demande par Machine Learning.
- Automatisation de l'alimentation du Data Warehouse.
- Mise en place d'alertes intelligentes.
- Optimisation dynamique du réapprovisionnement.
- Gestion des dates de péremption par lot.
- Amélioration de l'interface web.

## 18. Conclusion

PharmaBI propose une chaîne Business Intelligence complète,
depuis la préparation des données jusqu'à leur visualisation
dans Metabase et Gradio.

La solution permet d'identifier les situations critiques,
d'analyser les performances commerciales et d'orienter
les décisions d'approvisionnement et de gestion des stocks.

## 19. Équipe du projet

- Hanin Hamdi
- Lamis Zammeli
- Dhouha Hajri
- Islem Ouesleti

### Encadrante

Sirine Berrbibe

### Établissement

Institut Supérieur de Gestion

### Année universitaire

2026-2027

### Module

Business Intelligence
