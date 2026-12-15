# ce 
import pandas as pd
from sqlalchemy import create_engine # sql alchemy est utilisé pour se connecter à la base de données PostgreSQL

df = pd.read_csv("data/eco2mix.csv", sep=";")

# on vérifie si la colonne "Date - Heure" est présente, sinon on utilise les colonnes "Date" et "Heure"
if "Date - Heure" in df.columns:
    horodatage = pd.to_datetime(df["Date - Heure"], utc=True)
else:
    # Date et Heure sont en heure locale française
    horodatage = (
        pd.to_datetime(df["Date"] + " " + df["Heure"])
        .dt.tz_localize("Europe/Paris", ambiguous="NaT", nonexistent="NaT")
        .dt.tz_convert("UTC")
    )

# on crée un DataFrame avec les colonnes horodatage, consommation_mw et prevision_rte_j1_mw
out = pd.DataFrame({
    "horodatage": horodatage,
    "consommation_mw": df["Consommation (MW)"],
    "prevision_rte_j1_mw": df["Prévision J-1 (MW)"],
    #ajout de prévision j 
    "prevision_rte_j_mw": df["Prévision J (MW)"],

})

# on supprime les lignes avec des valeurs manquantes et les doublons, puis on trie par horodatage
out = out.dropna(subset=["horodatage", "consommation_mw"])
out = out.drop_duplicates(subset="horodatage").sort_values("horodatage")

# on charge les données dans la base de données PostgreSQL
engine = create_engine("postgresql+psycopg2://energie:energie@localhost:5432/energie")
# on remplace la table "consommation" si elle existe déjà, sinon on la crée
out.to_sql("consommation", engine, if_exists="replace", index=False)
print(f"{len(out)} lignes chargées, de {out['horodatage'].min()} à {out['horodatage'].max()}")

#après chargement on observe 12 lignes manquantes par rapport aux données éco2mix csv. Nous allons étudier cela dans le fichier sql
