// Step 5-7 | Graph projection dan Louvain V2. Jangan membuat projection dua kali. Jika nama telah ada, lihat maintenance/reset_projection_example.cypher. Louvain.write menyimpan property.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 5 - Membuat Graph Projection
CALL gds.graph.project(
  'tourismGraphV2',
  ['Place', 'Category', 'Location'],
  {
     TYPE_OF: {
        orientation: 'UNDIRECTED'
     },
     LOCATED_AT: {
        orientation: 'UNDIRECTED'

      }
  }
)
YIELD graphName, nodeCount,
   relationshipCount, projectMillis
RETURN *;

// Step 6 - Menjalankan Louvain
CALL gds.louvain.write(
  'tourismGraphV2',
  {
     writeProperty: 'communityIdV2'
  }
)
YIELD communityCount,
    modularity,
    modularities,
    nodePropertiesWritten
RETURN *;

// Step 7.1 - Distribusi komunitas
MATCH (p:Place)
WHERE p.communityIdV2 IS NOT NULL
RETURN p.communityIdV2 AS community,
    count(p) AS total_places
ORDER BY total_places DESC;

// Step 7.2 - Profil komunitas berdasarkan kategori
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
WHERE p.communityIdV2 IS NOT NULL
RETURN p.communityIdV2 AS community,
    c.name AS category,
    count(DISTINCT p) AS total_places
ORDER BY community, total_places DESC;

// Step 7.3 - Profil komunitas berdasarkan lokasi
MATCH (p:Place)-[:LOCATED_AT]->(l:Location)
WHERE p.communityIdV2 IS NOT NULL
RETURN p.communityIdV2 AS community,
    l.name AS location,
    count(DISTINCT p) AS total_places
ORDER BY community, total_places DESC;

// Step 7.4 - Profil komunitas berdasarkan karakteristik destinasi
MATCH (p:Place)
WHERE p.communityIdV2 IS NOT NULL
RETURN
  p.communityIdV2 AS community,
  count(p) AS total_places,
  round(avg(p.rating_normalized), 2) AS avg_rating,
  round(avg(p.price), 2) AS avg_price,
  min(p.price) AS min_price,
  max(p.price) AS max_price,
  round(avg(p.duration_minutes), 2) AS avg_duration,
  count(p.duration_minutes) AS known_duration

ORDER BY total_places DESC;

// Step 7.5 - Visualisasi hasil Louvain V2
MATCH (p:Place)-[r:TYPE_OF|LOCATED_AT]->(n)
WHERE p.communityIdV2 IS NOT NULL
RETURN p, r, n;
