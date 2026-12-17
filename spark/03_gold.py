from pyspark.sql import SparkSession, functions as F

spark = SparkSession.builder.appName("Retail Gold") \
    .master("local[2]").getOrCreate()
spark.sparkContext.setLogLevel("WARN")

p = spark.read.parquet("datalake/silver/produits")
l = spark.read.parquet("datalake/silver/lignes_commandes")

# Ventes enrichies : chaque ligne avec son produit, son CA et sa marge
v = l.join(p.select("produit_id", "nom", "categorie"),
           "produit_id", "inner")
v = v.withColumn("chiffre_affaires",
                 F.col("quantite") * F.col("prix_unitaire"))
v = v.withColumn("marge", F.col("quantite") *
                 (F.col("prix_unitaire") - F.col("cout_unitaire")))

# CA et marge par catégorie
r = v.groupBy("categorie").agg(
    F.sum("quantite").alias("quantite_vendue"),
    F.sum("chiffre_affaires").alias("ca_total"),
    F.sum("marge").alias("marge_totale"))
r.write.mode("overwrite").parquet(
    "datalake/gold/ventes_par_categorie")
r.createOrReplaceTempView("ventes")
spark.sql("SELECT * FROM ventes ORDER BY ca_total DESC").show()

# Travail demandé : CA par produit et top 10
pr = v.groupBy("produit_id", "nom", "categorie").agg(
    F.sum("quantite").alias("quantite_vendue"),
    F.sum("chiffre_affaires").alias("ca_total"))
pr.write.mode("overwrite").parquet("datalake/gold/ventes_par_produit")
pr.orderBy(F.desc("ca_total")).show(10)

# Extension : CA par magasin (lignes -> commandes -> magasins)
c = spark.read.parquet("datalake/silver/commandes")
m = spark.read.parquet("datalake/silver/magasins")
mg = v.join(c.select("commande_id", "magasin_id"), "commande_id") \
    .join(m.select("magasin_id", F.col("nom").alias("magasin")),
          "magasin_id") \
    .groupBy("magasin_id", "magasin").agg(
        F.sum("chiffre_affaires").alias("ca_total"))
mg.write.mode("overwrite").parquet("datalake/gold/ventes_par_magasin")
mg.orderBy(F.desc("ca_total")).show(20)

spark.stop()
