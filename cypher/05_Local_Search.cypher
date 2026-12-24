// Step 14 | Empat Local Search. Step 14.4 menggunakan nama komunitas agar tidak terikat ID lama.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 14.1 - Entity Retrieval
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE toLower(p.name) CONTAINS
  toLower('Monumen Nasional')

RETURN
  p.name AS destination,
  p.description AS description,
  c.name AS category,
  l.name AS location,
  p.price AS price,
  p.rating_normalized AS rating,
  p.duration_minutes AS duration,
  p.communityNameV3 AS community;

// Step 14.2 - Similar Destination Retrieval
MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)
MATCH (b)-[:TYPE_OF]->(c:Category)
MATCH (b)-[:LOCATED_AT]->(l:Location)

WHERE a.name = 'Monumen Nasional'

RETURN
  a.name AS reference_place,
  b.name AS recommended_place,
  c.name AS category,
  l.name AS location,
  b.price AS price,
  b.rating_normalized AS rating,
  b.communityNameV3 AS community,
  r.weight AS similarity_score,
  a.communityIdV3 = b.communityIdV3
     AS same_community

ORDER BY same_community DESC,
   similarity_score DESC,
   rating DESC,
   price ASC,
   recommended_place ASC

LIMIT 5;

// Step 14.3 - Preference-based Retrieval
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE l.name = 'Bandung'
 AND c.name = 'Cagar Alam'
 AND p.price <= 50000

 AND p.rating_normalized >= 4.5

RETURN
  p.name AS destination,
  c.name AS category,
  l.name AS location,
  p.price AS price,
  p.rating_normalized AS rating,
  p.communityNameV3 AS community,
  p.description AS description

ORDER BY rating DESC,
   price ASC,
   destination ASC

LIMIT 5;

// Step 14.4 - Community-based Retrieval
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE p.communityNameV3 = 'Wisata Alam'

RETURN
  p.name AS destination,
  c.name AS category,
  l.name AS location,
  p.price AS price,
  p.rating_normalized AS rating,
  p.communityNameV3 AS community

ORDER BY rating DESC,
   price ASC,
   destination ASC

LIMIT 10;
