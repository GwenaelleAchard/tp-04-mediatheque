# Recherche : sans tenir compte des majuscules ni des accents
GET {{base}}/api/documents
[Query]
titre: MISERABLES
HTTP 200
[Asserts]
jsonpath "$" count == 1
jsonpath "$[0].code" == "L-00001"
jsonpath "$[0].titre" == "Les Misérables"
jsonpath "$[0].type" == "LIVRE"
jsonpath "$[0].disponible" == false

# Au plus 20 résultats
GET {{base}}/api/documents
[Query]
titre: jardin
HTTP 200
[Asserts]
jsonpath "$" count == 20

# Aucun résultat : une liste vide, pas une erreur
GET {{base}}/api/documents
[Query]
titre: Germinal
HTTP 200
[Asserts]
jsonpath "$" count == 0

# Moins de 3 caractères : 400, avec un message
GET {{base}}/api/documents
[Query]
titre: le
HTTP 400
[Asserts]
jsonpath "$.erreur" exists

# Un document par son code
GET {{base}}/api/documents/V-00001
HTTP 200
[Asserts]
jsonpath "$.titre" == "Le Voyage de Chihiro"
jsonpath "$.type" == "DVD"
jsonpath "$.disponible" == true

GET {{base}}/api/documents/X-99999
HTTP 404
[Asserts]
jsonpath "$.erreur" exists
