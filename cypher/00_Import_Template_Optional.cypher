// TEMPLATE IMPORT BARU - bukan query import historis.
// Hanya untuk database BARU/KOSONG. Jangan jalankan pada database ETS 2 yang sudah berisi data.
// Unduh CSV yang benar dari Kaggle, letakkan di folder import instance, lalu ubah nama menjadi wisata.csv.
// Preview header dahulu. Jika schema berbeda, sesuaikan mapping sebelum menulis.
LOAD CSV WITH HEADERS FROM 'file:///wisata.csv' AS row
RETURN keys(row) AS headers, row AS sample
LIMIT 1;

// Preview jumlah baris. Tidak mengubah data.
LOAD CSV WITH HEADERS FROM 'file:///wisata.csv' AS row
RETURN count(row) AS csv_rows;

// Constraints kategori/lokasi, hanya pada database kosong atau setelah perbaikan duplikasi.
CREATE CONSTRAINT category_name_unique IF NOT EXISTS FOR (c:Category) REQUIRE c.name IS UNIQUE;
CREATE CONSTRAINT location_name_unique IF NOT EXISTS FOR (l:Location) REQUIRE l.name IS UNIQUE;
CREATE CONSTRAINT place_source_row_unique IF NOT EXISTS FOR (p:Place) REQUIRE p.source_row IS UNIQUE;

// Import template: identitas berdasarkan nomor baris CSV, bukan nama saja.
// Rerun hanya dengan file identik dan urutan baris sama. Jumlah baru mungkin berbeda dari 437 historis.
// Baris tanpa nama, kategori, atau kota tidak diimpor; periksa jumlah terlebih dahulu.
LOAD CSV WITH HEADERS FROM 'file:///wisata.csv' AS row
WITH row, linenumber() AS sourceRow
WHERE trim(coalesce(row.Place_Name, '')) <> ''
  AND trim(coalesce(row.Category, '')) <> ''
  AND trim(coalesce(row.City, '')) <> ''
MERGE (p:Place {source_row: sourceRow})
SET p.name = trim(row.Place_Name),
    p.description = row.Description,
    p.price = toIntegerOrNull(row.Price),
    p.rating = toFloatOrNull(row.Rating),
    p.duration_minutes = toIntegerOrNull(row.Time_Minutes),
    p.coordinates = row.Coordinate
MERGE (c:Category {name: trim(row.Category)})
MERGE (l:Location {name: trim(row.City)})
MERGE (p)-[:TYPE_OF]->(c)
MERGE (p)-[:LOCATED_AT]->(l)
RETURN count(p) AS imported_rows;
