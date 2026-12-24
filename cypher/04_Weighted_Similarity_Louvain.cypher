// Step 8-13 | Similarity 4-7, weighted/unweighted V3, profiling. Jalankan hanya bila per Place satu kategori dan lokasi. MERGE tidak menghapus relasi lama yang tidak lagi lolos threshold; gunakan graph yang bersih jika data berubah.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 8.1 - Preview similarity antardestinasi
MATCH (a:Place)-[:TYPE_OF]->(ca:Category),
   (a)-[:LOCATED_AT]->(la:Location)
MATCH (b:Place)-[:TYPE_OF]->(cb:Category),
   (b)-[:LOCATED_AT]->(lb:Location)

WHERE elementId(a) < elementId(b)

WITH DISTINCT a, b, ca, cb, la, lb

WITH a, b,
 CASE WHEN ca = cb THEN 3 ELSE 0 END
   AS category_score,
 CASE WHEN la = lb THEN 2 ELSE 0 END
   AS location_score,
 CASE WHEN abs(a.price - b.price) <= 20000
   THEN 1 ELSE 0 END AS price_score,
 CASE WHEN abs(a.rating_normalized -
          b.rating_normalized) <= 0.5
   THEN 1 ELSE 0 END AS rating_score

WITH a, b, category_score, location_score,
  price_score, rating_score,
  category_score + location_score +
  price_score + rating_score AS weight

WHERE weight >= 4

RETURN
  a.name AS place_a,
  b.name AS place_b,
  category_score,
  location_score,
  price_score,
  rating_score,
  weight

ORDER BY weight DESC, place_a, place_b
LIMIT 20;

// Step 8.2 - Menghitung calon relationship
MATCH (a:Place)-[:TYPE_OF]->(ca:Category),
   (a)-[:LOCATED_AT]->(la:Location)
MATCH (b:Place)-[:TYPE_OF]->(cb:Category),
   (b)-[:LOCATED_AT]->(lb:Location)

WHERE elementId(a) < elementId(b)

WITH DISTINCT a, b, ca, cb, la, lb

WITH
 CASE WHEN ca = cb THEN 3 ELSE 0 END +
 CASE WHEN la = lb THEN 2 ELSE 0 END +
 CASE WHEN abs(a.price - b.price) <= 20000
   THEN 1 ELSE 0 END +
 CASE WHEN abs(a.rating_normalized -
       b.rating_normalized) <= 0.5
   THEN 1 ELSE 0 END AS weight

RETURN weight,
   count(*) AS total_pairs
ORDER BY weight DESC;

// Step 8.3 - Membuat relationship SIMILAR_TO
MATCH (a:Place)-[:TYPE_OF]->(ca:Category),
   (a)-[:LOCATED_AT]->(la:Location)
MATCH (b:Place)-[:TYPE_OF]->(cb:Category),
   (b)-[:LOCATED_AT]->(lb:Location)

WHERE elementId(a) < elementId(b)

WITH DISTINCT a, b, ca, cb, la, lb

WITH a, b,
 CASE WHEN ca = cb THEN 3 ELSE 0 END
   AS category_score,
 CASE WHEN la = lb THEN 2 ELSE 0 END
   AS location_score,
 CASE WHEN abs(a.price - b.price) <= 20000
   THEN 1 ELSE 0 END AS price_score,
 CASE WHEN abs(a.rating_normalized -
          b.rating_normalized) <= 0.5
   THEN 1 ELSE 0 END AS rating_score

WITH a, b, category_score, location_score,
  price_score, rating_score,
  category_score + location_score +
  price_score + rating_score AS weight

WHERE weight >= 4

MERGE (a)-[r:SIMILAR_TO]->(b)

SET r.weight = toFloat(weight),
  r.category_score = category_score,
  r.location_score = location_score,
  r.price_score = price_score,
  r.rating_score = rating_score

RETURN count(r) AS total_relationships;

// Step 8.4 - Validasi relationship SIMILAR_TO
MATCH (:Place)-[r:SIMILAR_TO]->(:Place)

RETURN
  count(r) AS total_relationships,
  min(r.weight) AS min_weight,
  max(r.weight) AS max_weight,
  avg(r.weight) AS avg_weight;

// Step 8.4b - Distribusi bobot
MATCH (:Place)-[r:SIMILAR_TO]->(:Place)
RETURN r.weight AS weight,
    count(r) AS total
ORDER BY weight DESC;

// Step 8.5 - Cek isolated nodes
MATCH (p:Place)
WHERE NOT (p)-[:SIMILAR_TO]-(:Place)
RETURN p.name AS isolated_place,
    p.price AS price,
    p.rating_normalized AS rating;

// Step 9 - Membuat Weighted Graph Projection
CALL gds.graph.project(
  'tourismGraphV3',
  'Place',
  {
     SIMILAR_TO: {
        orientation: 'UNDIRECTED',
        properties: ['weight']
     }
  }
)
YIELD graphName, nodeCount,
    relationshipCount, projectMillis
RETURN *;

// Step 10 - Menjalankan Weighted Louvain
CALL gds.louvain.write(
  'tourismGraphV3',
  {
     relationshipWeightProperty: 'weight',
     writeProperty: 'communityIdV3'
  }
)
YIELD communityCount,
    modularity,
    modularities,
    nodePropertiesWritten
RETURN *;

// Step 11 - Unweighted Louvain V3
CALL gds.louvain.write(
  'tourismGraphV3',
  {
     writeProperty: 'communityIdV3Unweighted'
  }
)

YIELD communityCount,
   modularity,
   modularities,
   nodePropertiesWritten
RETURN *;

// Step 12.1 - Distribusi komunitas
MATCH (p:Place)
WHERE p.communityIdV3 IS NOT NULL
RETURN
  p.communityIdV3 AS community,
  count(p) AS total_places,
  round(count(p) * 100.0 / 437, 2)
     AS percentage
ORDER BY total_places DESC;

// Step 12.2 - Profil komunitas berdasarkan kategori
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
WHERE p.communityIdV3 IS NOT NULL
RETURN
  p.communityIdV3 AS community,
  c.name AS category,
  count(DISTINCT p) AS total_places
ORDER BY community, total_places DESC;

// Step 12.3 - Profil komunitas berdasarkan lokasi
MATCH (p:Place)-[:LOCATED_AT]->(l:Location)
WHERE p.communityIdV3 IS NOT NULL
RETURN
  p.communityIdV3 AS community,
  l.name AS location,
  count(DISTINCT p) AS total_places
ORDER BY community, total_places DESC;

// Step 12.4 - Profil komunitas berdasarkan karakteristik destinasi
MATCH (p:Place)
WHERE p.communityIdV3 IS NOT NULL
RETURN
  p.communityIdV3 AS community,
  count(p) AS total_places,
  round(avg(p.rating_normalized), 2)
     AS avg_rating,
  round(avg(p.price), 2) AS avg_price,
  percentileCont(p.price, 0.5)
     AS median_price,
  min(p.price) AS min_price,
  max(p.price) AS max_price,
  round(avg(p.duration_minutes), 2)
     AS avg_duration,
  count(p.duration_minutes) AS known_duration
ORDER BY total_places DESC;

// Step 12.5 - Mengidentifikasi destinasi representatif
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE p.communityIdV3 IS NOT NULL

WITH p.communityIdV3 AS community,
  p, c, l
ORDER BY p.rating_normalized DESC,
     p.price ASC,
     p.name ASC

WITH community,
  collect({
     name: p.name,
     category: c.name,
     location: l.name,
     rating: p.rating_normalized,
     price: p.price
  })[0..5] AS top_places

RETURN community, top_places
ORDER BY community;

// Step 12.6 - Analisis hubungan internal dan eksternal komunitas
MATCH (a:Place)-[r:SIMILAR_TO]->(b:Place)
WHERE a.communityIdV3 IS NOT NULL
 AND b.communityIdV3 IS NOT NULL

RETURN
  CASE
    WHEN a.communityIdV3 = b.communityIdV3
    THEN 'Internal Community'
    ELSE 'Inter Community'
  END AS relationship_group,
  count(r) AS total_relationships,
  round(avg(r.weight), 3) AS avg_weight,
  sum(r.weight) AS total_weight;

// Step 13 - Penamaan komunitas (adaptasi untuk run ulang).
// ID historis berubah setelah restart. Dasar nama: kategori dominan, lalu validasi profil.
// ID terbaru 24 Desember 2026: 13 Bahari, 24 Budaya, 274 Alam, 290 Hiburan, 357 Religi.
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
WHERE p.communityIdV3 IS NOT NULL
WITH p.communityIdV3 AS community, c.name AS category,
     count(DISTINCT p) AS total
ORDER BY community ASC, total DESC, category ASC
WITH community, head(collect(category)) AS dominant
WITH community,
     CASE dominant
         WHEN 'Bahari' THEN 'Wisata Bahari'
         WHEN 'Budaya' THEN 'Budaya dan Perbelanjaan'
         WHEN 'Pusat Perbelanjaan' THEN 'Budaya dan Perbelanjaan'
         WHEN 'Cagar Alam' THEN 'Wisata Alam'
         WHEN 'Taman Hiburan' THEN 'Hiburan dan Rekreasi'
         WHEN 'Tempat Ibadah' THEN 'Wisata Religi'
         ELSE 'Unclassified'
     END AS communityName
MATCH (p:Place)
WHERE p.communityIdV3 = community
SET p.communityNameV3 = communityName
RETURN community, communityName, count(p) AS totalDestinations
ORDER BY community;

// Step 13.1 - Validasi nama komunitas
MATCH (p:Place)
RETURN
  p.communityIdV3 AS community_id,

 p.communityNameV3 AS community_name,
 count(p) AS total_places
ORDER BY total_places DESC;
