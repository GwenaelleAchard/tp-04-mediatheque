# Mme Leroy emprunte Le Petit Prince
POST {{base}}/api/emprunts
{ "adherent": "A-0003", "document": "L-00002" }
HTTP 201
[Asserts]
jsonpath "$.adherent" == "A-0003"
jsonpath "$.document" == "L-00002"
jsonpath "$.dateRetourPrevue" matches /^\d{4}-\d{2}-\d{2}$/

# Le document n'est plus disponible
GET {{base}}/api/documents/L-00002
HTTP 200
[Asserts]
jsonpath "$.disponible" == false

# Un second emprunt du même document est refusé : 409
POST {{base}}/api/emprunts
{ "adherent": "E-0001", "document": "L-00002" }
HTTP 409
[Asserts]
jsonpath "$.erreur" exists

# Adhérent inconnu : 404
POST {{base}}/api/emprunts
{ "adherent": "Z-9999", "document": "V-00001" }
HTTP 404

# Champ manquant : 400
POST {{base}}/api/emprunts
{ "adherent": "A-0003" }
HTTP 400
