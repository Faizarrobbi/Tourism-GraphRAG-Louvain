// Step 16-20 | Integrasi OpenRouter; set parameter sesuai mode pada config/parameters.example.cypher secara lokal. CYPHER 5 diperlukan untuk kompatibilitas apoc.load.jsonParams. Hanya query bertanda API mengirim context/pertanyaan ke OpenRouter; tidak ada key literal dalam file. Model alias historis dapat berubah; verifikasi kolom model.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 16.2 - Menjalankan GraphRAG
CYPHER 5

MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE l.name = 'Bandung'
 AND c.name = 'Cagar Alam'
 AND p.price <= 50000
 AND p.rating_normalized >= 4.5

WITH p, c, l

ORDER BY p.rating_normalized DESC, p.price ASC

LIMIT 5

WITH collect(
   p.name + ' | ' + c.name + ' | ' + l.name +
   ' | Rp' + toString(p.price) +
   ' | rating ' + toString(p.rating_normalized) +
   ' | komunitas ' + coalesce(p.communityNameV3, '') +
   ' | ' + coalesce(p.description, '')
) AS lines

WITH apoc.text.join(lines, '\n') AS context

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',

  {
       method: 'POST',
       Authorization: 'Bearer ' + $apiKey,
       `Content-Type`: 'application/json'
  },

  apoc.convert.toJson({
    model: '~recursive/flint-latest:free',

     messages: [
       {
          role: 'system',
          content: 'Kamu adalah asisten rekomendasi wisata. Jawab hanya berdasarkan data yang diberikan. Jika data tidak tersedia, katakan tidak tahu. Gunakan bahasa Indonesia.'
       },
       {
          role: 'user',
          content: 'Data:\n' + context +
                 '\n\nPertanyaan: ' + $question
       }
     ]
  })

) YIELD value

RETURN
  value.model AS model,
  context AS retrieved_context,
  value.choices[0].message.content AS answer;

// Step 17.2 - Preview Retrieved Context
MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)
MATCH (b)-[:TYPE_OF]->(c:Category)
MATCH (b)-[:LOCATED_AT]->(l:Location)

WHERE toLower(a.name) = toLower($referencePlace)

RETURN
  a.name AS reference_place,
  b.name AS recommended_place,
  c.name AS category,
  l.name AS location,
  b.price AS price,
  b.rating_normalized AS rating,
  b.communityNameV3 AS community,
  r.category_score AS category_score,
  r.location_score AS location_score,
  r.price_score AS price_score,
  r.rating_score AS rating_score,
  r.weight AS similarity_score,
  a.communityIdV3 = b.communityIdV3
     AS same_community

ORDER BY same_community DESC,
   similarity_score DESC,
   rating DESC,
   price ASC,
   recommended_place ASC

LIMIT 5;

// Step 17.3 - Integrasi Similarity Search dengan OpenRouter
CYPHER 5

MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)
MATCH (b)-[:TYPE_OF]->(c:Category)
MATCH (b)-[:LOCATED_AT]->(l:Location)

WHERE toLower(a.name) = toLower($referencePlace)

WITH a, b, c, l, r,
  a.communityIdV3 = b.communityIdV3
    AS same_community

ORDER BY same_community DESC,
   r.weight DESC,
   b.rating_normalized DESC,
   b.price ASC,
   b.name ASC

LIMIT 5

WITH collect({
 reference_place: a.name,
 destination: b.name,

   category: c.name,
   location: l.name,
   price: b.price,
   rating: b.rating_normalized,
   community: b.communityNameV3,
   same_community: same_community,
   similarity_score: r.weight,
   category_score: r.category_score,
   location_score: r.location_score,
   price_score: r.price_score,
   rating_score: r.rating_score,
   description: left(
      coalesce(b.description, ''), 300
   )
}) AS destinations

WITH destinations,
  apoc.convert.toJson(destinations) AS context

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',

  {
       method: 'POST',
       Authorization: 'Bearer ' + $apiKey,
       `Content-Type`: 'application/json'
  },

  apoc.convert.toJson({
    model: '~recursive/flint-latest:free',
    temperature: 0.2,

       messages: [
         {
           role: 'system',
           content: 'Kamu adalah asisten rekomendasi wisata berbasis GraphRAG. Jawab hanya berdasarkan data yang diberikan. Jangan menambahkan destinasi di luar data. Tampilkan seluruh destinasi yang ditemukan. Sertakan nama, lokasi, harga, rating, komunitas, dan similarity score. Jelaskan alasan kemiripan berdasarkan category_score, location_score, price_score, dan rating_score. Similarity score maksimum adalah 7. Jangan menganggap similarity score sebagai kesamaan semantik atau persentase akurasi. Jika data kosong, katakan bahwa destinasi yang sesuai tidak ditemukan. Gunakan bahasa Indonesia.'
           },
           {
                role: 'user',
                content: 'Destinasi acuan: ' +
                       $referencePlace +
                       '\n\nData Knowledge Graph:\n' +
                       context +
                       '\n\nPertanyaan: ' + $question
           }
       ]
  })

) YIELD value

RETURN
  value.model AS model,
  size(destinations) AS retrieved_count,
  destinations AS retrieved_context,
  value.choices[0].message.content AS answer;

// Step 18.2 - Preview Community Retrieval
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE toLower(p.communityNameV3) =
  toLower($communityName)

RETURN
  p.name AS destination,
  c.name AS category,
  l.name AS location,
  p.price AS price,
  p.rating_normalized AS rating,
  p.communityIdV3 AS community_id,
  p.communityNameV3 AS community

ORDER BY rating DESC,
   price ASC,
   destination ASC

LIMIT 5;

// Step 18.3 - Integrasi Community Search dengan OpenRouter
CYPHER 5

MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE toLower(p.communityNameV3) =
  toLower($communityName)

WITH p, c, l

ORDER BY p.rating_normalized DESC,
   p.price ASC,
   p.name ASC

LIMIT 5

WITH collect({
   destination: p.name,
   category: c.name,
   location: l.name,
   price: p.price,
   rating: p.rating_normalized,
   duration: p.duration_minutes,
   community_id: p.communityIdV3,
   community: p.communityNameV3,
   description: left(
      coalesce(p.description, ''), 300
   )
}) AS destinations

WITH destinations,
  apoc.convert.toJson(destinations) AS context

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',

  {
       method: 'POST',
       Authorization: 'Bearer ' + $apiKey,
       `Content-Type`: 'application/json'
  },

  apoc.convert.toJson({
    model: '~recursive/flint-latest:free',
    temperature: 0.2,

       messages: [
         {
           role: 'system',
           content: 'Kamu adalah asisten rekomendasi wisata berbasis GraphRAG. Jawab hanya berdasarkan data Knowledge Graph yang diberikan. Tampilkan seluruh destinasi yang ditemukan. Sertakan nama, kategori, lokasi, harga, rating, dan komunitas. Jelaskan daya tarik setiap destinasi berdasarkan deskripsi yang tersedia. Komunitas merupakan hasil pengelompokan Weighted Louvain Community Detection. Jangan menganggap seluruh anggota komunitas memiliki kategori yang sama. Jika durasi kosong, katakan tidak tersedia. Jangan mengarang informasi tambahan. Jika data kosong, katakan destinasi tidak ditemukan. Harga dan rating berasal dari dataset penelitian, bukan informasi terkini. Gunakan bahasa Indonesia.'
           },
           {
                role: 'user',
                content: 'Komunitas yang dipilih: ' +
                       $communityName +
                       '\n\nData Knowledge Graph:\n' +
                       context +
                       '\n\nPertanyaan: ' + $question
           }
       ]
  })

) YIELD value

RETURN
  value.model AS model,
  size(destinations) AS retrieved_count,
  value.choices[0].finish_reason AS finish_reason,
  value.usage AS token_usage,
  value.error AS api_error,
  destinations AS retrieved_context,
  value.choices[0].message.content AS answer;

// Step 19.2 - Preview Global Search Retrieval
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
  max(p.price) AS max_price,
  sum(
     CASE WHEN p.price = 0
     THEN 1 ELSE 0 END
  ) AS free_destinations

ORDER BY total_places DESC;

// Step 19.3 - Integrasi Global Search dengan OpenRouter
CYPHER 5

MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE p.communityIdV3 IS NOT NULL

WITH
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
 max(p.price) AS max_price,
 sum(
    CASE WHEN p.price = 0
    THEN 1 ELSE 0 END
 ) AS free_destinations

ORDER BY total_places DESC

WITH collect({
 community_id: community_id,
 community_name: community_name,
 total_places: total_places,
 categories: categories,
 locations: locations,
 avg_rating: avg_rating,

   avg_price: avg_price,
   median_price: median_price,
   min_price: min_price,
   max_price: max_price,
   free_destinations: free_destinations
}) AS communities,
sum(total_places) AS total_destinations

WITH communities,
  total_destinations,
  apoc.convert.toJson({
     total_destinations: total_destinations,
     total_communities: size(communities),
     communities: communities
  }) AS context

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',

  {
       method: 'POST',
       Authorization: 'Bearer ' + $apiKey,
       `Content-Type`: 'application/json'
  },

  apoc.convert.toJson({
    model: '~recursive/flint-latest:free',
    temperature: 0.2,

       messages: [
         {
           role: 'system',
           content: 'Kamu adalah asisten analisis wisata berbasis GraphRAG. Jawab hanya berdasarkan ringkasan komunitas dari Knowledge Graph yang diberikan. Komunitas merupakan hasil pengelompokan Weighted Louvain Community Detection. Jelaskan karakteristik seluruh komunitas. Bandingkan jumlah destinasi, kategori, lokasi, rata-rata rating, rata-rata harga, median harga, dan jumlah destinasi gratis. Gunakan median harga sebagai indikator utama keterjangkauan komunitas. Identifikasi komunitas terbesar, komunitas paling terjangkau, dan komunitas dengan rata-rata rating tertinggi. Jangan menganggap seluruh anggota komunitas memiliki kategori yang sama. Jangan mengarang informasi di luar data. Harga dan rating berasal dari dataset penelitian, bukan informasi terkini. Jika data kosong, katakan data tidak tersedia. Gunakan bahasa Indonesia dan sajikan jawaban secara terstruktur.'
           },
           {
                role: 'user',
                content: 'Ringkasan Knowledge Graph:\n' +
                       context +
                       '\n\nPertanyaan: ' + $question
           }
       ]
  })

) YIELD value

RETURN
  value.model AS model,
  size(communities) AS retrieved_communities,
  total_destinations AS analyzed_destinations,
  value.choices[0].finish_reason AS finish_reason,
  value.usage AS token_usage,
  value.error AS api_error,
  communities AS retrieved_context,
  value.choices[0].message.content AS answer;

// Step 20.2 - Dynamic Graph Retrieval
CYPHER 5

CALL () {

  // PREFERENCE & COMMUNITY-BASED SEARCH

  MATCH (p:Place)-[:TYPE_OF]->(c:Category)

MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE (
 $searchMode = 'preference'

    AND ($location IS NULL OR
      toLower(l.name) = toLower($location))

    AND ($category IS NULL OR
      toLower(c.name) = toLower($category))

    AND ($maxPrice IS NULL OR
      p.price <= $maxPrice)

    AND ($minRating IS NULL OR
      p.rating_normalized >= $minRating)
)
OR (
  $searchMode = 'community'

    AND toLower(p.communityNameV3) =
     toLower($communityName)
)

WITH p, c, l

ORDER BY p.rating_normalized DESC,
   p.price ASC,
   p.name ASC

LIMIT $resultLimit

RETURN {
  destination: p.name,
  category: c.name,
  location: l.name,
  price: p.price,
  rating: p.rating_normalized,
  community: p.communityNameV3,
  community_id: p.communityIdV3,
  description: left(
     coalesce(p.description, ''), 300
  )
} AS item

UNION ALL

// SIMILARITY-BASED SEARCH

MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)
MATCH (b)-[:TYPE_OF]->(c:Category)
MATCH (b)-[:LOCATED_AT]->(l:Location)

WHERE $searchMode = 'similarity'
 AND toLower(a.name) =

   toLower($referencePlace)

WITH a, b, c, l, r,
  a.communityIdV3 = b.communityIdV3
    AS same_community

ORDER BY same_community DESC,
   r.weight DESC,
   b.rating_normalized DESC,
   b.price ASC,
   b.name ASC

LIMIT $resultLimit

RETURN {
  reference_place: a.name,
  destination: b.name,
  category: c.name,
  location: l.name,
  price: b.price,
  rating: b.rating_normalized,
  community: b.communityNameV3,
  same_community: same_community,
  similarity_score: r.weight,
  category_score: r.category_score,
  location_score: r.location_score,
  price_score: r.price_score,
  rating_score: r.rating_score,
  description: left(
     coalesce(b.description, ''), 300
  )
} AS item

UNION ALL

// GLOBAL SEARCH

MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE $searchMode = 'global'
 AND p.communityIdV3 IS NOT NULL

WITH
 p.communityIdV3 AS community_id,
 p.communityNameV3 AS community,
 count(p) AS total_places,
 collect(DISTINCT c.name) AS categories,
 collect(DISTINCT l.name) AS locations,
 round(avg(p.rating_normalized), 2)
    AS avg_rating,
 round(avg(p.price), 2) AS avg_price,
 percentileCont(p.price, 0.5)
    AS median_price,
 min(p.price) AS min_price,

      max(p.price) AS max_price,
      sum(
         CASE WHEN p.price = 0
         THEN 1 ELSE 0 END
      ) AS free_destinations

    RETURN {
      community_id: community_id,
      community: community,
      total_places: total_places,
      categories: categories,
      locations: locations,
      avg_rating: avg_rating,
      avg_price: avg_price,
      median_price: median_price,
      min_price: min_price,
      max_price: max_price,
      free_destinations: free_destinations
    } AS item
}

WITH item
ORDER BY item.same_community DESC,
    item.similarity_score DESC,
    item.rating DESC,
    item.price ASC,
    item.destination ASC,
    item.total_places DESC

WITH collect(item) AS results

RETURN
  $searchMode AS search_mode,
  $question AS question,
  size(results) AS retrieved_count,
  results AS retrieved_context;

// Step 20.3 - Integrasi Dynamic Retrieval dengan OpenRouter
CYPHER 5

CALL () {

    // PREFERENCE & COMMUNITY-BASED SEARCH

    MATCH (p:Place)-[:TYPE_OF]->(c:Category)
    MATCH (p)-[:LOCATED_AT]->(l:Location)

    WHERE (
     $searchMode = 'preference'

      AND ($location IS NULL OR
        toLower(l.name) = toLower($location))

      AND ($category IS NULL OR
        toLower(c.name) = toLower($category))

    AND ($maxPrice IS NULL OR
      p.price <= $maxPrice)

    AND ($minRating IS NULL OR
      p.rating_normalized >= $minRating)
)
OR (
  $searchMode = 'community'

    AND toLower(p.communityNameV3) =
     toLower($communityName)
)

WITH p, c, l

ORDER BY p.rating_normalized DESC,
   p.price ASC,
   p.name ASC

LIMIT $resultLimit

RETURN {
  destination: p.name,
  category: c.name,
  location: l.name,
  price: p.price,
  rating: p.rating_normalized,
  community: p.communityNameV3,
  community_id: p.communityIdV3,
  description: left(
     coalesce(p.description, ''), 300
  )
} AS item

UNION ALL

// SIMILARITY-BASED SEARCH

MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)
MATCH (b)-[:TYPE_OF]->(c:Category)
MATCH (b)-[:LOCATED_AT]->(l:Location)

WHERE $searchMode = 'similarity'
 AND toLower(a.name) =
  toLower($referencePlace)

WITH a, b, c, l, r,
  a.communityIdV3 = b.communityIdV3
    AS same_community

ORDER BY same_community DESC,
   r.weight DESC,
   b.rating_normalized DESC,
   b.price ASC,

     b.name ASC

LIMIT $resultLimit

RETURN {
  reference_place: a.name,
  destination: b.name,
  category: c.name,
  location: l.name,
  price: b.price,
  rating: b.rating_normalized,
  community: b.communityNameV3,
  same_community: same_community,
  similarity_score: r.weight,
  category_score: r.category_score,
  location_score: r.location_score,
  price_score: r.price_score,
  rating_score: r.rating_score,
  description: left(
     coalesce(b.description, ''), 300
  )
} AS item

UNION ALL

// GLOBAL SEARCH

MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE $searchMode = 'global'
 AND p.communityIdV3 IS NOT NULL

WITH
 p.communityIdV3 AS community_id,
 p.communityNameV3 AS community,
 count(p) AS total_places,
 collect(DISTINCT c.name) AS categories,
 collect(DISTINCT l.name) AS locations,
 round(avg(p.rating_normalized), 2)
    AS avg_rating,
 round(avg(p.price), 2) AS avg_price,
 percentileCont(p.price, 0.5)
    AS median_price,
 min(p.price) AS min_price,
 max(p.price) AS max_price,
 sum(
    CASE WHEN p.price = 0
    THEN 1 ELSE 0 END
 ) AS free_destinations

RETURN {
  community_id: community_id,
  community: community,
  total_places: total_places,

      categories: categories,
      locations: locations,
      avg_rating: avg_rating,
      avg_price: avg_price,
      median_price: median_price,
      min_price: min_price,
      max_price: max_price,
      free_destinations: free_destinations
    } AS item
}

WITH item
ORDER BY item.same_community DESC,
    item.similarity_score DESC,
    item.rating DESC,
    item.price ASC,
    item.destination ASC,
    item.total_places DESC

WITH collect(item) AS results

WITH results
WHERE size(results) > 0

WITH results,
  apoc.convert.toJson(results) AS context

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',

    {
         method: 'POST',
         Authorization: 'Bearer ' + $apiKey,
         `Content-Type`: 'application/json'
    },

    apoc.convert.toJson({
      model: '~recursive/flint-latest:free',
      temperature: 0.2,

         messages: [
           {
             role: 'system',
             content: 'Kamu adalah asisten rekomendasi wisata berbasis GraphRAG. Jawab hanya berdasarkan data Knowledge Graph yang diberikan. Sesuaikan jawaban dengan search mode: PREFERENCE: Berikan rekomendasi berdasarkan preferensi. SIMILARITY: Jelaskan alasan kemiripan berdasarkan similarity score dan komponen bobot. COMMUNITY: Berikan rekomendasi berdasarkan keanggotaan komunitas hasil Weighted Louvain. GLOBAL: Ringkas dan bandingkan komunitas berdasarkan data agregasi yang tersedia. Gunakan median harga sebagai indikator keterjangkauan. Similarity score maksimum adalah 7. Similarity score bukan persentase akurasi. Jangan mengarang informasi. Jangan menambahkan destinasi di luar data. Jika informasi tidak tersedia, katakan tidak tersedia. Harga dan rating berasal dari dataset penelitian, bukan informasi terkini. Jawab secara ringkas, langsung, terstruktur, dan menggunakan bahasa Indonesia.'
           },
           {
                role: 'user',
                content:
                   'Search mode: ' + $searchMode +
                   '\n\nData Knowledge Graph:\n' +
                   context +
                   '\n\nPertanyaan: ' + $question
           }
       ]
  })

) YIELD value

RETURN
  $searchMode AS search_mode,
  value.model AS model,
  size(results) AS retrieved_count,
  value.choices[0].finish_reason AS finish_reason,
  value.usage AS token_usage,
  value.error AS api_error,
  results AS retrieved_context,
  value.choices[0].message.content AS answer;
