from pyspark.sql import SparkSession

# Vérifie que Spark démarre en local avec 2 cœurs
spark = SparkSession.builder.appName("Test Retail") \
    .master("local[2]").getOrCreate()
spark.range(10).show()
spark.stop()
