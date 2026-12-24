// Step 22.8 - mapping ID terbaru per 24 Desember 2026.
// HANYA untuk hasil Louvain ETS 2 yang sudah diverifikasi memiliki ID dan distribusi berikut.
// Bila ID berbeda, gunakan Step 13 pada 04_Weighted_Similarity_Louvain.cypher, lalu cek kategori dominan.
// Step 22.8 - Memperbaiki nama komunitas
MATCH (p:Place)
WHERE p.communityIdV3 IN [13, 24, 274, 290, 357]
SET p.communityNameV3 =
  CASE p.communityIdV3
    WHEN 13 THEN 'Wisata Bahari'
    WHEN 24 THEN 'Budaya dan Perbelanjaan'
    WHEN 274 THEN 'Wisata Alam'
    WHEN 290 THEN 'Hiburan dan Rekreasi'
    WHEN 357 THEN 'Wisata Religi'

  END
RETURN p.communityIdV3 AS communityId,
   p.communityNameV3 AS communityName,
   count(p) AS totalDestinations
ORDER BY communityId;

// Step 22.13 - Finalisasi Ground Truth Q5
MATCH (p:Place)
WHERE p.communityIdV3 IS NOT NULL
RETURN p.communityIdV3 AS communityId,
    p.communityNameV3 AS communityName,
    count(p) AS totalDestinations,
    round(avg(p.price), 2) AS averagePrice,
    round(avg(p.rating_normalized), 2) AS averageRating
ORDER BY averagePrice ASC;
