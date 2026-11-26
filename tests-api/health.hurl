# L'API est démarrée et répond
GET {{base}}/health
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.status" == "UP"
