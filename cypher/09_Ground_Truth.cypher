// Step 22 | Ground truth final Q1-Q5 dan validasi; gunakan graph bersih. Langkah 22.8-22.9 dipisah ke maintenance. Q3/Q5 memakai query final, bukan yang sebelum perbaikan.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 22.2 - Ground Truth Q1
MATCH (p:Place)-[:LOCATED_AT]->(l:Location)
WHERE p.name = 'Monumen Nasional'
RETURN DISTINCT p.name AS destination,
    l.name AS city;

// Step 22.3 - Ground Truth Q2
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
WHERE p.name = 'Monumen Nasional'
RETURN DISTINCT p.name AS destination,
    c.name AS category;

// Step 22.12 - Finalisasi Ground Truth Q3
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
   <-[:TYPE_OF]-(other:Place)
WHERE p.name = 'Monumen Nasional'
 AND other <> p
RETURN DISTINCT other.name AS destination,
    c.name AS category,
    other.rating_normalized AS rating,
    other.price AS price
ORDER BY rating DESC, price ASC, destination ASC
LIMIT 5;

// Step 22.5 - Ground Truth Q4
MATCH (p:Place)-[r:SIMILAR_TO]-(other:Place)
   -[:LOCATED_AT]->(l:Location)
WHERE p.name = 'Monumen Nasional'
 AND r.weight = 7
 AND other <> p
RETURN l.name AS city,
    count(DISTINCT other) AS totalDestinations
ORDER BY totalDestinations DESC, city ASC;

// Step 22.13 - Finalisasi Ground Truth Q5
MATCH (p:Place)
WHERE p.communityIdV3 IS NOT NULL
RETURN p.communityIdV3 AS communityId,
    p.communityNameV3 AS communityName,
    count(p) AS totalDestinations,
    round(avg(p.price), 2) AS averagePrice,
    round(avg(p.rating_normalized), 2) AS averageRating
ORDER BY averagePrice ASC;

// Step 22.6.2 - Validasi integritas kategori
MATCH (c:Category)
RETURN c.name AS category,
    count(c) AS totalNodes
ORDER BY category;

// Step 22.10 - Validasi jumlah node
MATCH (n)
RETURN labels(n) AS label, count(n) AS total;

// Step 22.11 - Validasi relationship
MATCH ()-[r]->()
RETURN type(r) AS relationship,
    count(r) AS total;
