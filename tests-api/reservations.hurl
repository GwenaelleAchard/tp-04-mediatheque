# M. Petit réserve Les Misérables, emprunté par Mme Dupont
POST {{base}}/api/reservations
{ "adherent": "A-0002", "document": "L-00001" }
HTTP 201
[Asserts]
jsonpath "$.statut" == "EN_ATTENTE"
jsonpath "$.dateLimiteRetrait" == null
[Captures]
date_reservation: jsonpath "$.dateReservation"

# La réservation apparaît dans la liste de M. Petit
GET {{base}}/api/adherents/A-0002/reservations
HTTP 200
[Asserts]
jsonpath "$" count == 1
jsonpath "$[0].document" == "L-00001"
jsonpath "$[0].dateReservation" == "{{date_reservation}}"

# R2 : une seconde réservation du même document est refusée -> 409 (contrat)
POST {{base}}/api/reservations
{ "adherent": "A-0002", "document": "L-00001" }
HTTP 409
[Asserts]
jsonpath "$.erreur" exists

# R1 : un document disponible en rayon ne se réserve pas -> 409
POST {{base}}/api/reservations
{ "adherent": "A-0002", "document": "V-00001" }
HTTP 409

# Mme Dupont ne peut pas réserver le document qu'elle a emprunté -> 409
POST {{base}}/api/reservations
{ "adherent": "A-0001", "document": "L-00001" }
HTTP 409

# Adhérent inconnu -> 404
GET {{base}}/api/adherents/Z-9999/reservations
HTTP 404
