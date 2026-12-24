// Step 1-4 | Validasi data, schema dan versi GDS.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 1 - Cek node yang sudah tersedia
MATCH (n)
RETURN labels(n) AS node_type,
     count(n) AS total;

// Step 2 - Cek relationship
MATCH ()-[r]->()
RETURN type(r) AS relationship_type,
     count(r) AS total;

// Step 3.1 - Cek property Location
MATCH (l:Location)
RETURN properties(l) AS properties;

// Step 3.2 - Cek property Place
MATCH (p:Place)
RETURN properties(p) AS properties
LIMIT 3;

// Step 3.3 - Cek property Category
MATCH (c:Category)
RETURN properties(c) AS properties;

// Step 3.4 - Cek distribusi destinasi berdasarkan lokasi
MATCH (p:Place)-[:LOCATED_AT]->(l:Location)
RETURN properties(l) AS location,
    count(DISTINCT p) AS total_places
ORDER BY total_places DESC;

// Step 3.5 - Validasi arah relationship
MATCH (a)-[r]->(b)
RETURN labels(a) AS source,
    type(r) AS relationship,
    labels(b) AS target,
    count(r) AS total;

// Step 3.6 - Validasi rating
MATCH (p:Place)
RETURN p.rating AS rating,
    count(p) AS total
ORDER BY rating DESC;

// Step 3.7 - Validasi data numerik
MATCH (p:Place)
RETURN
  min(p.rating) AS min_rating,
  max(p.rating) AS max_rating,
  avg(p.rating) AS avg_rating,
  min(p.price) AS min_price,
  max(p.price) AS max_price,
  min(p.duration_minutes) AS min_duration,

  max(p.duration_minutes) AS max_duration;

// Step 3.8 - Validasi kelengkapan property
MATCH (p:Place)
RETURN
  count(p) AS total_places,
  count(p.name) AS has_name,
  count(p.description) AS has_description,
  count(p.rating) AS has_rating,
  count(p.price) AS has_price,
  count(p.duration_minutes) AS has_duration,
  count(p.coordinates) AS has_coordinates;

// Step 4 - Cek Graph Data Science
RETURN gds.version();

// Pemeriksaan tambahan: setiap Place memiliki persis satu kategori dan lokasi.
// Jika hasil tidak kosong, selesaikan masalah integritas sebelum membentuk graph.
MATCH (p:Place)
WITH p, COUNT { (p)-[:TYPE_OF]->(:Category) } AS categoryLinks,
        COUNT { (p)-[:LOCATED_AT]->(:Location) } AS locationLinks
WHERE categoryLinks <> 1 OR locationLinks <> 1
RETURN p.name AS place, categoryLinks, locationLinks;

// Cek APOC untuk integrasi model. Query ini tidak mengirim permintaan ke API.
RETURN apoc.version() AS apocVersion;

// Cek katalog GDS sebelum membuat projection.
CALL gds.graph.list() YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;
