# Tourism GraphRAG — Weighted Louvain

Sistem rekomendasi destinasi wisata di Pulau Jawa (lima kota dalam dataset) menggunakan **Neo4j Graph Data Science**, **Weighted Louvain Community Detection**, **Local/Global Search**, dan **OpenRouter**. Prototipe akademik berbasis Neo4j Desktop dan Cypher, bukan aplikasi web produksi. Harga dan rating adalah data penelitian, bukan informasi terkini.

## Hasil utama (24 Desember 2026)

| Komponen | Hasil teramati |
|---|---:|
| Place / Category / Location | 437 / 6 / 5 |
| Total node | 448 |
| TYPE_OF / LOCATED_AT | 437 / 437 |
| SIMILAR_TO | 31.895 |
| Total relationship | 32.769 |
| Weighted Louvain | 5 komunitas |
| Community coverage | 100% |
| Category purity (weighted) | 96,57% |
| Baseline (LLM Judge) | 2/5 = 40% |
| GraphRAG (LLM Judge) | 5/5 = 100% |

![Perbandingan akurasi dan token](docs/evaluation_chart.png)

Akurasi ini hanya berlaku untuk **lima pertanyaan uji tetap**, bukan klaim akurasi umum. Tiga jawaban baseline merupakan abstention, bukan halusinasi. Q3 GraphRAG benar secara isi tetapi menyertakan asumsi kategori acuan. Groundedness belum dinilai secara independen. Detail: [Evaluasi](docs/EVALUATION.md).

## Arsitektur

![Arsitektur GraphRAG](docs/architecture.png)
![Skema Knowledge Graph](docs/graph_schema.png)

- **Place**: name, description, price, rating, rating_normalized, duration_minutes, coordinates. **Category** dan **Location**: name.
- **TYPE_OF** (Place → Category), **LOCATED_AT** (Place → Location), **SIMILAR_TO** (Place → Place, satu relasi per pasangan; diproyeksikan undirected).
- Bobot: kategori sama = 3; kota sama = 2; selisih harga ≤ Rp20.000 = 1; selisih rating ≤ 0,5 = 1. Buat relasi jika bobot ≥ 4 (maksimal 7). Ini similarity berbasis aturan, bukan embedding/similarity semantik.
- Louvain V3 berbobot: communityIdV3. Eksperimen tanpa bobot: communityIdV3Unweighted.
- Local Search: entitas, similarity, preferensi, komunitas. Global Search: agregasi komunitas.
- Dynamic Search memilih parameter mode secara eksplisit; bukan routing pertanyaan natural language otomatis.

## Dataset

[Kaggle — Wisata (rizkiafiffahrudin)](https://www.kaggle.com/datasets/rizkiafiffahrudin/wisata).

Dataset mentah tidak didistribusikan; unduh dari sumber dan ikuti ketentuan lisensinya. Panduan: [data/README.md](data/README.md).

## Prasyarat

1. Neo4j Desktop (lingkungan pengujian Desktop 2.3.1), instance lokal. Dataset proyek sebelumnya sudah diimpor pada instance ETS 2.
2. Plugin **Graph Data Science (GDS)** dan **APOC Core** yang kompatibel dengan DBMS. Pada pemulihan proyek terlihat plugin 2026.11.0 dan 2026.11.0-core. Jalankan RETURN gds.version(); dan RETURN apoc.version(); untuk memeriksa versi aktual.
3. OpenRouter API key milik sendiri dan koneksi internet hanya untuk query LLM; tidak dibutuhkan untuk validasi, GDS, atau retrieval tanpa API.
4. Python 3 opsional untuk menghitung ulang rekap CSV offline.

Neo4j Desktop > Instances > Plugins. Jika GDS tidak ditemukan, cek instance aktif, install GDS/APOC lalu restart. Referensi: [GDS installation](https://neo4j.com/docs/graph-data-science/current/installation/), [Neo4j Desktop](https://neo4j.com/docs/desktop/current/), [APOC](https://neo4j.com/docs/apoc/current/), [OpenRouter](https://openrouter.ai/docs/quickstart).

## Cara menjalankan

> **Jalankan blok query satu per satu melalui Neo4j Desktop > Query. Jangan mengeksekusi semua file sekaligus.** SET, MERGE, Louvain.write, constraints, dan penggabungan node memodifikasi database; gunakan backup. Jangan import ulang jika database final sudah tersedia.

### A. Persiapkan graph

- Jika database proyek sudah berisi Place, Category, Location dan relationship, **lewati impor**. Jalankan file 01 untuk validasi.
- Database baru: ikuti [panduan dataset](data/README.md). File 00_Import_Template_Optional.cypher merupakan **template berdasarkan header PRD**, bukan query impor historis. PRD 439 record vs hasil database 437 Place belum direkonsiliasi; jangan menghapus baris agar secara paksa sama.
- Jika kategori ganda, lakukan preview dan backup dahulu, lalu lihat [maintenance/repair_categories.cypher](maintenance/repair_categories.cypher). Pada 24 Des, 12 Category/874 TYPE_OF diperbaiki menjadi 6/437.
- Projection pada katalog GDS bersifat in-memory. Jika nama projection sudah ada, lihat [maintenance/reset_projection_example.cypher](maintenance/reset_projection_example.cypher). Drop projection tidak menghapus node database.

### B. Community detection dan retrieval

| File | Step |
|---|---|
| [01_Data_Validation.cypher](cypher/01_Data_Validation.cypher) | 1–4 |
| [02_Preprocessing.cypher](cypher/02_Preprocessing.cypher) | 3.9–3.12 |
| [03_Louvain_V2.cypher](cypher/03_Louvain_V2.cypher) | 5–7 |
| [04_Weighted_Similarity_Louvain.cypher](cypher/04_Weighted_Similarity_Louvain.cypher) | 8–13 |
| [05_Local_Search.cypher](cypher/05_Local_Search.cypher) | 14 |
| [06_Global_Search.cypher](cypher/06_Global_Search.cypher) | 15 |

Urutan: jalankan 01. Jika graph perlu dibangun ulang, jalankan 02, 03, 04; kemudian 05–06. V1 awal tersedia opsional dalam experiments/.

ID Louvain dapat berubah saat run ulang; Step 13 menamai komunitas berdasarkan kategori dominan (validasi profil). ID aktual terakhir dapat dilihat di [communities.csv](evaluation/communities.csv). File maintenance penamaan khusus hanya untuk run dengan ID yang telah diverifikasi.

### C. Integrasi OpenRouter

1. Buka [config/parameters.example.cypher](config/parameters.example.cypher). Eksekusi perintah :param yang diperlukan di Query, simpan API key hanya di sesi lokal.
2. Buka [07_OpenRouter_Integration.cypher](cypher/07_OpenRouter_Integration.cypher). Untuk Step 16–19 gunakan parameter mode dan blok yang sesuai.
3. Step 20.2 hanya preview retrieval; Step 20.3 mengirim konteks ke LLM. Pastikan kolom answer terisi; periksa model, error dan finish_reason jika tersedia.
4. CYPHER 5 digunakan untuk kompatibilitas prosedur APOC lama pada instance yang memakai Cypher 25. Peringatan deprecation berbeda dari error.
5. Timeout/404/429 merupakan kegagalan API, bukan jawaban salah. Endpoint gratis dapat berubah; jika mengganti model, dokumentasikan eksperimen baru dan gunakan model yang sama pada kedua kondisi.

### D. Pengujian dan evaluasi

| File | Step |
|---|---|
| [08_Graph_Evaluation.cypher](cypher/08_Graph_Evaluation.cypher) | 21 |
| [09_Ground_Truth.cypher](cypher/09_Ground_Truth.cypher) | 22 |
| [10_Baseline_LLM.cypher](cypher/10_Baseline_LLM.cypher) | 23 |
| [11_GraphRAG_LLM.cypher](cypher/11_GraphRAG_LLM.cypher) | 24 |
| [12_LLM_Judge.cypher](cypher/12_LLM_Judge.cypher) | 25 |
| [evaluation/summary.json](evaluation/summary.json) | 26 |

- Set :param testId => 'Q1', lalu jalankan query 10 serta 11 secara terpisah. Ulang Q2–Q5. Gold hanya untuk penilaian, tidak dikirim ke generator baseline.
- Generator alias ~recursive/flint-latest:free menghasilkan recursive/flint-v1.1:free dengan temperature 0.2. Judge aktual nvidia/nemotron-3.5-lightning:free dengan temperature 0.
- Alias latest dapat berubah. Cocokkan kolom model respons sebelum membandingkan.
- File 12 menilai **jawaban historis yang terekam** (Q1 blok pertama; Q2–Q5 blok kedua dengan testId). Untuk jawaban baru, buat salinan dan sesuaikan input, jangan mengganti hasil historis.
- Rekap offline: python evaluation/recalculate.py.
- Token bergantung pada keluaran dan panjang prompt; tidak menjamin semua GraphRAG lebih hemat.

## Isi repository

- **cypher/** — skrip Step 1–25, dikelompokkan menurut tahapan.
- **config/** — contoh parameter tanpa credential.
- **data/** — sumber dan panduan impor.
- **evaluation/** — lima pertanyaan, jawaban aktual, skor judge, token, komunitas, ringkasan Step 26, skrip rekap.
- **docs/** — diagram dan ringkasan evaluasi, catatan reproduksi.
- **maintenance/** — perbaikan kategori/ID komunitas/projection opsional.
- **experiments/** — V1 awal dan usulan perbaikan Q3 terpisah.

## Keamanan dan batasan

- Jangan commit API key, password, URI instance privat, database dump, log atau screenshot parameter. Rotasi key yang pernah dibagikan.
- Paket disusun dari dokumen coding terbaru dan output 24 Desember 2026; line-wrap PDF dirapikan, script impor/penamaan disediakan sebagai adaptasi. Lihat [catatan reproduksi](docs/REPRODUCIBILITY.md).
- Paket diperiksa secara statis dan skor/token dihitung ulang. Tidak dieksekusi terhadap database Neo4j atau OpenRouter pengguna. Hasil adalah observasi eksperimen historis, bukan hasil uji ulang paket ini.
- Laporan formal final dan link video demo ditambahkan pada tahap pengumpulan selanjutnya. Ringkasan evaluasi terbaru tersedia; laporan lama yang memakai ID berbeda tidak diikutkan.

## Referensi

- Blondel et al. (2008), *Fast unfolding of communities in large networks*, DOI: 10.1088/1742-5468/2008/10/P10008.
- Lewis et al. (2020), *Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks*, https://arxiv.org/abs/2005.11401.
- Edge et al. (2024), *From Local to Global: A Graph RAG Approach to Query-Focused Summarization*, https://arxiv.org/abs/2404.16130. Proyek ini mengadaptasi konsep Local/Global Search, bukan reproduksi seluruh pipeline Microsoft.
- Neo4j GDS: https://neo4j.com/docs/graph-data-science/current/
- OpenRouter: https://openrouter.ai/docs/
