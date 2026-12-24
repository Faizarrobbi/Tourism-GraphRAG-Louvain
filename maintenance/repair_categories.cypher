// Step 22.9 - PERBAIKAN OPSIONAL untuk database dengan kategori ganda.
// BACKUP database sebelum menjalankan blok merge. Preview dulu; tidak perlu jika sudah 6 kategori.
// APOC harus aktif. Hanya gabungkan Category dengan name yang identik; bukan Place.
// Step 22.6.2 - Validasi integritas kategori
MATCH (c:Category)
RETURN c.name AS category,
    count(c) AS totalNodes
ORDER BY category;

// Step 22.9 - Menggabungkan node Category yang terduplikasi
MATCH (c:Category)
WITH c.name AS category, collect(c) AS nodes
WHERE size(nodes) > 1
CALL apoc.refactor.mergeNodes(nodes, {
   properties: 'discard',
   mergeRels: true,
   avoidDuplicates: true,
   countMerge: false
})
YIELD node
RETURN node.name AS category;

// Step 22.10 - Validasi jumlah node
MATCH (n)
RETURN labels(n) AS label, count(n) AS total;

// Step 22.11 - Validasi relationship
MATCH ()-[r]->()
RETURN type(r) AS relationship,
    count(r) AS total;

// Validasi relasi per Place. Hasil seharusnya tidak ada baris.
MATCH (p:Place)
WITH p, COUNT { (p)-[:TYPE_OF]->(:Category) } AS nCategory,
        COUNT { (p)-[:LOCATED_AT]->(:Location) } AS nLocation
WHERE nCategory <> 1 OR nLocation <> 1
RETURN p.name AS place, nCategory, nLocation;

// Setelah bersih, opsional: cegah duplikasi kategori di masa depan.
CREATE CONSTRAINT category_name_unique IF NOT EXISTS
FOR (c:Category) REQUIRE c.name IS UNIQUE;
