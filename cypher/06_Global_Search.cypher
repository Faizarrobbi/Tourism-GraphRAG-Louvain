// Step 15 | Global Search: ringkasan, perbandingan dan pola.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 15.1 - Community Summary Retrieval
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE p.communityIdV3 IS NOT NULL

RETURN
  p.communityIdV3 AS community_id,
  p.communityNameV3 AS community_name,
  count(p) AS total_places,
  collect(DISTINCT c.name) AS categories,
  collect(DISTINCT l.name) AS locations,
  round(avg(p.rating_normalized), 2)
     AS avg_rating,
  round(avg(p.price), 2) AS avg_price,
  percentileCont(p.price, 0.5)
     AS median_price,
  min(p.price) AS min_price,

  max(p.price) AS max_price

ORDER BY total_places DESC;

// Step 15.2 - Community Comparison Retrieval
MATCH (p:Place)
WHERE p.communityIdV3 IS NOT NULL

RETURN
  p.communityNameV3 AS community,
  count(p) AS total_places,
  round(avg(p.price), 2) AS avg_price,
  percentileCont(p.price, 0.5)
     AS median_price,
  round(avg(p.rating_normalized), 2)
     AS avg_rating

ORDER BY median_price ASC, avg_price ASC;

// Step 15.3 - Tourism Pattern Retrieval
MATCH (p:Place)-[:LOCATED_AT]->(l:Location)

WHERE p.communityIdV3 IS NOT NULL

RETURN
  l.name AS location,
  p.communityNameV3 AS community,
  count(p) AS total_places,
  round(avg(p.rating_normalized), 2)
     AS avg_rating,
  round(avg(p.price), 2) AS avg_price

ORDER BY location ASC,
   total_places DESC;
