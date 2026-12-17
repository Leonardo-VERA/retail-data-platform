from pathlib import Path

from pyspark.sql import SparkSession

# Travail demandé : volumes Bronze / Silver et tailles fichier brut / Parquet
spark = SparkSession.builder.appName("Retail Volumes") \
    .master("local[2]").getOrCreate()
spark.sparkContext.setLogLevel("WARN")


def taille_ko(chemin):
    # Un fichier brut, ou les fichiers part-*.parquet d'un dossier Silver
    p = Path(chemin)
    fichiers = p.glob("*.parquet") if p.is_dir() else [p]
    return round(sum(f.stat().st_size for f in fichiers) / 1024)


resultats = []
for nom in ["produits", "clients", "magasins", "commandes",
            "lignes_commandes"]:
    if nom == "clients":
        brut = "datalake/bronze/clients.json"
        bronze = spark.read.json(brut, multiLine=True)
    else:
        brut = f"datalake/bronze/{nom}.csv"
        bronze = spark.read.csv(brut, header=True)
    silver = spark.read.parquet(f"datalake/silver/{nom}")
    resultats.append((nom, bronze.count(), silver.count(),
                      taille_ko(brut), taille_ko(f"datalake/silver/{nom}")))

spark.createDataFrame(resultats, ["table", "lignes_bronze", "lignes_silver",
                                  "brut_ko", "parquet_ko"]).show()
spark.stop()
