import pandas as pd

#Acquerir les données comme celui de ingest.py
df = pd.read_json("data/clients.json")
print("Clients lu :", len(df))

#control sur les données propres
assert df["client_id"].is_unique, "clients : client_id non unique"
print("Données d'origine : client_id unique -> C'est OK")


#creation d'une copie et on inyecte un doublon, La 1er ligne
df_test = df.copy()
df_test = pd.concat([df_test, df_test.head(1)], ignore_index=True)


# on observe le doublon introduit
print("Lignes dans la copie :", len(df_test))
print("Doublons affectés :", df_test.duplicated().sum())

#on rejoue le meme controle que ingest.py sur la copie; il dooit normalment échouer:

try:
    assert df_test["client_id"].is_unique, "clients : client_id non unique"
    print("Erreur : le doublon n'a pas été détecté")
except AssertionError as e:
    print("Doublon détecté, chargement bloqué ->", e)

#il doit donc rien restaurer
print("Données d'origine toujours valides :", df["client_id"].is_unique)