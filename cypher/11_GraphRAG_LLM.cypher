// Step 24.2-24.6 | GraphRAG untuk Q1-Q5, routing ditentukan oleh testId. Query asli dipertahankan (Q3 tidak eksplisit mengirim kategori destinasi acuan); jangan ganti hasil historis.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 24.2 - GraphRAG Q1
CYPHER 5
WITH [
   {id: 'Q1', question: 'Di kota mana Monumen Nasional berada?'},
   {id: 'Q2', question: 'Monumen Nasional termasuk kategori wisata apa?'},
   {id: 'Q3', question: 'Apa lima destinasi wisata dengan kategori yang sama dengan Monumen Nasional dan rating tertinggi, selain Monumen Nasional? Jika rating sama, urutkan berdasarkan harga terendah lalu nama secara alfabetis.'},
   {id: 'Q4', question: 'Kota apa saja yang memiliki destinasi dengan skor similarity 7 terhadap Monumen Nasional, dan berapa jumlahnya per kota?'},
   {id: 'Q5', question: 'Komunitas wisata manakah yang memiliki rata-rata harga tiket terendah dan rata-rata rating tertinggi? Sebutkan nilainya.'}
] AS questions

UNWIND questions AS test

WITH test
WHERE test.id = $testId

CALL (test) {

  // Q1 — Location Retrieval
  WITH test
  WHERE test.id = 'Q1'

  MATCH (p:Place {name: 'Monumen Nasional'})
    -[:LOCATED_AT]->(l:Location)

  RETURN DISTINCT {
    destination: p.name,
    city: l.name
  } AS item

  UNION ALL

  // Q2 — Category Retrieval
  WITH test
  WHERE test.id = 'Q2'

MATCH (p:Place {name: 'Monumen Nasional'})
  -[:TYPE_OF]->(c:Category)

RETURN DISTINCT {
  destination: p.name,
  category: c.name
} AS item

UNION ALL

// Q3 — Multi-hop Retrieval
WITH test
WHERE test.id = 'Q3'

MATCH (p:Place {name: 'Monumen Nasional'})
  -[:TYPE_OF]->(c:Category)
  <-[:TYPE_OF]-(other:Place)
WHERE other <> p

WITH DISTINCT
  other.name AS destination,
  c.name AS category,
  other.rating_normalized AS rating,
  other.price AS price

ORDER BY rating DESC, price ASC, destination ASC
LIMIT 5

RETURN {
  destination: destination,
  category: category,
  rating: rating,
  price: price
} AS item

UNION ALL

// Q4 — Similarity Retrieval
WITH test
WHERE test.id = 'Q4'

MATCH (p:Place {name: 'Monumen Nasional'})
  -[r:SIMILAR_TO]-(other:Place)
  -[:LOCATED_AT]->(l:Location)
WHERE r.weight = 7 AND other <> p

WITH l.name AS city,
  count(DISTINCT other) AS totalDestinations

RETURN {
  city: city,
  similarityWeight: 7,
  totalDestinations: totalDestinations
} AS item

    UNION ALL

    // Q5 — Global Community Comparison
    WITH test
    WHERE test.id = 'Q5'

    MATCH (p:Place)
    WHERE p.communityIdV3 IS NOT NULL

    WITH p.communityIdV3 AS communityId,
      p.communityNameV3 AS communityName,
      count(p) AS totalDestinations,
      round(avg(p.price), 2) AS averagePrice,
      round(avg(p.rating_normalized), 2) AS averageRating

    RETURN {
      communityId: communityId,
      communityName: communityName,
      totalDestinations: totalDestinations,
      averagePrice: averagePrice,
      averageRating: averageRating
    } AS item
}

WITH test, collect(item) AS retrievedContext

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
            content: 'Jawab pertanyaan dalam bahasa Indonesia secara ringkas dan akurat. Jika konteks dataset diberikan, gunakan konteks tersebut sebagai acuan. Jika tidak diberikan, gunakan pengetahuan yang tersedia. Jangan mengarang fakta atau angka. Nyatakan jika informasi tidak dapat dipastikan.'
         },
         {
            role: 'user',
            content: 'Konteks dataset:\n' +
                   apoc.convert.toJson(retrievedContext) +
                   '\n\nPertanyaan:\n' + test.question
         }
      ]
   })
) YIELD value

RETURN test.id AS questionId,
   test.question AS question,

    value.model AS model,
    size(retrievedContext) AS retrievedCount,
    retrievedContext,
    value.choices[0].message.content AS answer,
    value.choices[0].finish_reason AS finishReason,
    value.usage AS tokenUsage,
    value.error AS apiError;
