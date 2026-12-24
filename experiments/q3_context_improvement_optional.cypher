// Usulan perbaikan konteks untuk Q3 (BELUM diuji).
// Ini hanya retrieval preview; tidak mengganti benchmark asli 24 Des 2026.
// Mengirim atribut destinasi acuan sebagai konteks tambahan, bukan mengubah hasil ranking.
MATCH (p:Place {name:'Monumen Nasional'})-[:TYPE_OF]->(c:Category)<-[:TYPE_OF]-(other:Place)
WHERE other <> p
WITH DISTINCT p.name AS referencePlace, c.name AS referenceCategory,
     other.name AS destination, other.rating_normalized AS rating, other.price AS price
ORDER BY rating DESC, price ASC, destination ASC
LIMIT 5
RETURN {referencePlace: referencePlace, referenceCategory: referenceCategory,
        destination: destination, category: referenceCategory, rating: rating, price: price} AS item;
