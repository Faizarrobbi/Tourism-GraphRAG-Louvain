// Step 21 | Evaluasi integritas, modularity dan retrieval. Projection evaluasi per waktu; P@5 adalah kepatuhan terhadap filter pada satu skenario, bukan akurasi rekomendasi umum.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 21.1.1 - Validasi jumlah node
MATCH (n)
RETURN labels(n) AS node_type,
    count(n) AS total
ORDER BY total DESC;

// Step 21.1.2 - Validasi jumlah relationship
MATCH ()-[r]->()
RETURN type(r) AS relationship_type,
    count(r) AS total
ORDER BY total DESC;

// Step 21.1.3 - Validasi community coverage
MATCH (p:Place)
RETURN
  count(p) AS total_places,

  count(p.communityIdV2) AS clustered_v2,
  count(p.communityIdV3) AS clustered_v3,
  count(p.communityIdV3Unweighted)
     AS clustered_unweighted,
  count(p.communityNameV3)
     AS named_communities,
  round(
     count(p.communityIdV3) * 100.0 /
     count(p), 2
  ) AS coverage_percentage;

// Step 21.2.1 - Membuat Evaluation Graph Projection
CALL gds.graph.project(
  'tourismEvaluationGraph',
  {
     Place: {
        properties: [
           'communityIdV3',
           'communityIdV3Unweighted'
        ]
     }
  },
  {
     SIMILAR_TO: {
        orientation: 'UNDIRECTED',
        properties: ['weight']
     }
  }
)
YIELD graphName, nodeCount, relationshipCount
RETURN *;

// Step 21.2.2 - Evaluasi komunitas Weighted
CALL gds.modularity.stats(
  'tourismEvaluationGraph',
  {
     communityProperty: 'communityIdV3',
     relationshipWeightProperty: 'weight'
  }
)
YIELD nodeCount,
    relationshipCount,
    communityCount,
    modularity
RETURN *;

// Step 21.2.3 - Evaluasi komunitas Unweighted pada weighted graph
CALL gds.modularity.stats(
  'tourismEvaluationGraph',
  {
     communityProperty: 'communityIdV3Unweighted',
     relationshipWeightProperty: 'weight'
  }
)

YIELD nodeCount,
   relationshipCount,
   communityCount,
   modularity
RETURN *;

// Step 21.2.4 - Community Category Purity
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
WHERE p.communityIdV3 IS NOT NULL

WITH p.communityIdV3 AS community,
  c.name AS category,
  count(DISTINCT p) AS total

ORDER BY community, total DESC, category ASC

WITH community,
  collect({
     category: category,
     total: total
  }) AS categories,
  sum(total) AS community_size

RETURN
  community,
  categories[0].category AS dominant_category,
  categories[0].total AS dominant_count,
  community_size,
  round(
     categories[0].total * 100.0 /
     community_size, 2
  ) AS purity_percentage

ORDER BY community_size DESC;

// Step 21.3.1 - Preference-based Retrieval Evaluation
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)

WHERE l.name = 'Bandung'
 AND c.name = 'Cagar Alam'
 AND p.price <= 50000
 AND p.rating_normalized >= 4.5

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
   rating: p.rating_normalized
}) AS results

WITH results,
  [r IN results WHERE
     r.location = 'Bandung'
     AND r.category = 'Cagar Alam'
     AND r.price <= 50000
     AND r.rating >= 4.5
  ] AS relevant

RETURN
  size(results) AS retrieved_count,
  size(relevant) AS relevant_count,
  round(size(relevant) / 5.0, 2)
     AS precision_at_5,
  results AS retrieved_context;

// Step 21.3.2 - Similarity-based Retrieval Evaluation
MATCH (a:Place)-[r:SIMILAR_TO]-(b:Place)

WHERE a.name = 'Monumen Nasional'

WITH a, b, r,
  a.communityIdV3 = b.communityIdV3
     AS same_community

ORDER BY same_community DESC,
   r.weight DESC,
   b.rating_normalized DESC,
   b.price ASC,
   b.name ASC

LIMIT 5

RETURN
  count(b) AS retrieved_count,
  round(avg(r.weight), 2)
     AS avg_similarity,
  min(r.weight) AS min_similarity,
  max(r.weight) AS max_similarity,
  sum(
     CASE WHEN same_community
     THEN 1 ELSE 0 END
  ) AS same_community_count;

// Step 21.3.3 - Community-based Retrieval Evaluation
MATCH (p:Place)

WHERE p.communityNameV3 = 'Wisata Bahari'

WITH p

ORDER BY p.rating_normalized DESC,
   p.price ASC,
   p.name ASC

LIMIT 5

RETURN
  count(p) AS retrieved_count,
  collect(DISTINCT p.communityIdV3)
    AS community_ids,
  collect(DISTINCT p.communityNameV3)
    AS community_names,
  round(avg(p.rating_normalized), 2)
    AS avg_rating;

// Step 21.3.4 - Global Search Coverage Evaluation
MATCH (p:Place)

WHERE p.communityIdV3 IS NOT NULL

RETURN
  count(DISTINCT p.communityIdV3)
    AS total_communities,
  count(p) AS analyzed_destinations,
  round(avg(p.rating_normalized), 2)
    AS overall_avg_rating,
  min(p.price) AS minimum_price,
  max(p.price) AS maximum_price;
