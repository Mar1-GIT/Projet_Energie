import pandas as pd
from sqlalchemy import create_engine

df = pd.read_csv("data/eco2mix.csv", sep=";")

if "Date - Heure" in df.columns:
    horodatage = pd.to_datetime(df["Date - Heure"], utc=True)
else:
    # Date et Heure sont en heure locale française
    horodatage = (
        pd.to_datetime(df["Date"] + " " + df["Heure"])
        .dt.tz_localize("Europe/Paris", ambiguous="NaT", nonexistent="NaT")
        .dt.tz_convert("UTC")
    )

out = pd.DataFrame({
    "horodatage": horodatage,
    "consommation_mw": df["Consommation (MW)"],
    "prevision_rte_j1_mw": df["Prévision J-1 (MW)"],
})

out = out.dropna(subset=["horodatage", "consommation_mw"])
out = out.drop_duplicates(subset="horodatage").sort_values("horodatage")

engine = create_engine("postgresql+psycopg2://energie:energie@localhost:5432/energie")
out.to_sql("consommation", engine, if_exists="replace", index=False)

print(f"{len(out)} lignes chargées, de {out['horodatage'].min()} à {out['horodatage'].max()}")