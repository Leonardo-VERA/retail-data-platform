from pyspark.sql import SparkSession, functions as F

spark = SparkSession.builder.appName("Retail Silver") \
    .master("local[2]").getOrCreate()
spark.sparkContext.setLogLevel("WARN")

# Clé métier de chaque source
keys = {"produits": "produit_id", "clients": "client_id",
        "magasins": "magasin_id", "commandes": "commande_id",
        "lignes_commandes": "ligne_id"}

for nom, cle in keys.items():
    # Lecture Bronze : JSON pour les clients, CSV pour le reste
    if nom == "clients":
        df = spark.read.json("datalake/bronze/clients.json",
                             multiLine=True)
    else:
        df = spark.read.csv(f"datalake/bronze/{nom}.csv",
                            header=True, inferSchema=True)
    # Clé renseignée et unique
    df = df.dropna(subset=[cle]).dropDuplicates([cle])
    # Montants en décimal exact, puis règles métier sur les lignes
    if nom == "lignes_commandes":
        df = df.withColumn("prix_unitaire",
                           F.col("prix_unitaire").cast("decimal(18,2)"))
        df = df.withColumn("cout_unitaire",
                           F.col("cout_unitaire").cast("decimal(18,2)"))
        df = df.filter((F.col("quantite") > 0) &
                       (F.col("prix_unitaire") >= 0) &
                       (F.col("cout_unitaire") >= 0))
    # Zone Silver : Parquet (colonnaire, compressé, schéma conservé)
    df.write.mode("overwrite").parquet(f"datalake/silver/{nom}")
    print(nom, df.count())

spark.stop()
