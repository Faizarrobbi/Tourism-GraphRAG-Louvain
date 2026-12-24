// Step 3.9-3.12 | Normalisasi rating. SET mengubah Place. Backup dahulu.

// Step 3.9 - Preview normalisasi (dari dokumentasi eksperimen awal).
MATCH (p:Place)
RETURN p.rating AS original_rating,
       CASE WHEN p.rating > 5 THEN toFloat(p.rating) / 10.0 ELSE toFloat(p.rating) END AS normalized_rating,
       count(p) AS total
ORDER BY original_rating DESC;

// Step 3.10 - Simpan rating hasil normalisasi
MATCH (p:Place)
SET p.rating_normalized =
  CASE
    WHEN p.rating > 5
    THEN toFloat(p.rating) / 10.0
    ELSE toFloat(p.rating)
  END
RETURN count(p) AS updated_places;

// Step 3.11 - Validasi hasil normalisasi
MATCH (p:Place)
RETURN
  min(p.rating_normalized) AS min_rating,
  max(p.rating_normalized) AS max_rating,
  avg(p.rating_normalized) AS avg_rating,
  count(p.rating_normalized) AS total;

// Step 3.12 - Cek destinasi dengan harga tertinggi
MATCH (p:Place)-[:TYPE_OF]->(c:Category)
MATCH (p)-[:LOCATED_AT]->(l:Location)
RETURN
  p.name AS place,
  c.name AS category,
  l.name AS location,
  p.price AS price
ORDER BY price DESC
LIMIT 10;
