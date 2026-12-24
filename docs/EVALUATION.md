# Evaluasi final — 24 Desember 2026

## Desain

Lima pertanyaan tetap: dua fakta satu hop (Q1, Q2), dua multi-hop 2 hop (Q3, Q4), satu perbandingan komunitas (Q5). Query ground truth read-only pada graph bersih. Baseline tanpa konteks graph, GraphRAG dengan konteks Cypher menggunakan generator yang sama. Mode retrieval ditetapkan per pertanyaan, bukan uji klasifikasi otomatis. Q5 menggunakan agregasi global, bukan traversal tiga-hop eksplisit.

Generator: Recursive Flint v1.1 (recursive/flint-v1.1:free), temperature 0.2. Judge: NVIDIA Nemotron 3.5 Lightning (nvidia/nemotron-3.5-lightning:free), temperature 0. Judge menerima pertanyaan, ground truth, dan dua jawaban A/B; label metode tidak dimasukkan ke prompt; urutan dibalik pada Q2/Q4. Percobaan Gemma yang gagal (404/429) bukan hasil judge.

Rubrik: 1 = benar dan lengkap; 0,5 = benar sebagian; 0 = salah atau tidak terjawab. Accuracy = total skor / 5 × 100%.

## Skor

| Pertanyaan | Ground truth | Tanpa RAG | GraphRAG |
|---|---|---:|---:|
| Q1 | Jakarta | 1 | 1 |
| Q2 | Budaya | 1 | 1 |
| Q3 | Freedom Library (5,0); Kauman Pakualaman Yogyakarta (5,0); Galeri Indonesia Kaya (4,8); Balai Kota Surabaya (4,7); Jalan Braga (4,7) | 0 (abstention) | 1 |
| Q4 | Jakarta, 29 destinasi | 0 (abstention) | 1 |
| Q5 | Wisata Religi; Rp588,24; rating 4,71 | 0 (abstention) | 1 |
| **Total** | | **2/5** | **5/5** |
| **Akurasi** | | **40%** | **100%** |

Q3 GraphRAG benar secara daftar, tetapi LLM mengasumsikan kategori referensi Budaya sebab konteks kandidat tidak eksplisit memuat kategori Monumen Nasional. Ini kelemahan konteks; hasil asli dipertahankan. Usulan perbaikan retrieval Q3 terpisah dan belum diuji.

Sebagian alasan judge untuk Q3–Q5 mengatakan baseline mengabaikan gold. Ini kurang tepat karena generator baseline tidak menerima gold. Skor 0 menunjukkan tidak terjawab, bukan halusinasi fakta. Judge accuracy tidak menguji seluruh klaim terhadap retrieved_context secara independen.

## Token dan biaya

| Pertanyaan | Baseline prompt | Baseline completion | GraphRAG prompt | GraphRAG completion | Judge total |
|---|---:|---:|---:|---:|---:|
| Q1 | 80 | 418 | 103 | 62 | 928 |
| Q2 | 82 | 1.187 | 105 | 202 | 1.511 |
| Q3 | 121 | 6.072 | 249 | 1.671 | 2.671 |
| Q4 | 99 | 1.072 | 127 | 286 | 1.935 |
| Q5 | 108 | 289 | 297 | 502 | 1.392 |
| **Jumlah** | **490** | **9.038** | **881** | **2.723** | **8.437** |

Baseline total 9.528; GraphRAG total 3.604; pengurangan 5.924 token atau 62,17%. Token judge 8.437 tidak dimasukkan ke total generator. Reasoning tokens tidak ditambahkan lagi. Q5 GraphRAG lebih banyak token dibanding baseline; pengurangan agregat tidak menjamin efisiensi umum. Biaya tercatat 0 USD pada permintaan berhasil; bukan jaminan harga masa depan. Waktu respons tidak direkap karena bukti lengkap per skenario tidak tersedia.

## Integritas dan komunitas

- 448 node: 437 Place, 6 Category, 5 Location.
- 32.769 relasi: 437 TYPE_OF, 437 LOCATED_AT, 31.895 SIMILAR_TO.
- Semua Place memiliki komunitas V3 (coverage 100%).
- Weighted Louvain: 5 komunitas (135, 128, 107, 50, 17). Category purity = 422/437 = 96,57%.
- ID terbaru dan karakteristik komunitas tersedia di evaluation/communities.csv; penamaan disesuaikan setelah restart.
- Step 21 terdahulu mendokumentasikan weighted modularity 0,478844 dan partisi unweighted pada weighted evaluation graph 0,480386. Hasil tidak membuktikan weighted lebih unggul secara modularity. Ini observasi terdahulu, bukan pengukuran ulang paket. P@5 preferensi = 1 pada satu skenario filter Bandung, bukan relevansi pengguna independen.

## Berkas evaluasi

- evaluation/test_questions.csv: pertanyaan dan gold.
- evaluation/evaluation_results.csv: jawaban generator aktual (line-wrap PDF dirapikan), skor judge dan catatan interpretasi.
- evaluation/judge_scores.csv: urutan metode, skor, rangkuman alasan (bukan transkrip verbatim).
- evaluation/token_usage.csv: token prompt, completion, total.
- evaluation/summary.json: rekap final.
- evaluation/recalculate.py: menghitung ulang skor dan token.

Ukuran uji kecil, query ditetapkan per pertanyaan, dan tidak ada repeated trial; hasil menunjukkan kelayakan prototipe, bukan jaminan performa umum.
