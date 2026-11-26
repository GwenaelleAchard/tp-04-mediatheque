GET {{base}}/api/documents
[Query]
titre: germinal
HTTP 200
[Asserts]
duration < 300
jsonpath "$" count == 0
