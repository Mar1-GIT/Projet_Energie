import pandas as pd

df = pd.read_csv("data/eco2mix_complet.csv", sep=";")
print(df.columns.tolist())  # pour repérer le nom exact de la colonne date

df["date"] = pd.to_datetime(df["Date"])  # adaptez "Date" si le nom est différent
df = df[(df["date"] >= "2023-01-01") & (df["date"] <= "2025-12-31")]

df.to_csv("data/eco2mix.csv", sep=";", index=False)
print(df.shape)