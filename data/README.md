# Dataset wisata

Sumber: https://www.kaggle.com/datasets/rizkiafiffahrudin/wisata

CSV mentah tidak disertakan karena izin redistribusi belum diverifikasi. Unduh dari Kaggle menurut ketentuan sumber. Cakupan eksperimen: Jakarta, Bandung, Yogyakarta, Semarang, Surabaya.

Database proyek memiliki 437 Place, 6 Category, 5 Location. PRD mencatat 439 record sumber; penyebab selisih belum dikonfirmasi. Jangan menghapus/mengubah record agar angka dipaksakan sama dengan eksperimen.

## Mapping berdasarkan kolom PRD

| CSV | Neo4j |
|---|---|
| Place_Name | Place.name |
| Description | Place.description |
| Price | Place.price (integer) |
| Rating | Place.rating (float), lalu rating_normalized |
| Time_Minutes | Place.duration_minutes (integer jika valid, null bila tidak tersedia) |
| Coordinate | Place.coordinates (representasi mentah) |
| Category | Category.name + TYPE_OF |
| City | Location.name + LOCATED_AT |

Cek header CSV sebenarnya. Query import historis tidak tersedia dalam coding Step 1–26. Pemetaan di atas adalah template dari PRD dan property graph yang diamati, bukan klaim reproduksi import identik.

## Impor opsional pada database baru

1. Buat instance/database baru di Neo4j Desktop, install GDS/APOC.
2. Unduh CSV dan periksa header. Masukkan ke folder import pada instance lokal, namai wisata.csv.
3. Jalankan blok preview dari cypher/00_Import_Template_Optional.cypher. Sesuaikan mapping bila perlu.
4. Jika cocok, jalankan blok constraints dan import template. Template memakai nomor baris sebagai identitas, bukan menyatukan record dengan nama sama. Jangan jalankan pada database yang sudah terisi atau file yang urutannya berubah. Alternatif: Neo4j Desktop Data Importer sesuai mapping di atas.
5. Periksa jumlah row/node/relasi, nilai null, rating dan numerik melalui file 01. Catat perbedaan.

Jika graph ETS 2 sudah tersedia, langsung lanjut ke validasi tanpa impor.
