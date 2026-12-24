# Catatan reproduksi dan perubahan paket

Sumber: dokumentasi coding terbaru Step 1–26 dan keluaran pengujian 24 Desember 2026. Dokumen dan screenshot parameter asli tidak disalin karena berpotensi mengandung kredensial. Diagram arsitektur/skema berasal dari dokumentasi proyek.

Perubahan pengemasan:
- Skrip dikelompokkan menurut tahapan, pemisah halaman dibuang, wrap teks prompt PDF dirapikan.
- Step 3.9 preview dan V1 opsional dilengkapi dari dokumentasi awal.
- Template import baru disusun dari header PRD; file mentah dan exact query import historis tidak tersedia. Selisih 439 vs 437 belum direkonsiliasi.
- Step 13 menamai komunitas berdasarkan kategori dominan, bukan ID lama. Step 14.4 memakai nama Wisata Alam, bukan ID 232. Mapping 24 Desember 2026 tersedia sebagai maintenance, bukan mapping universal.
- Step 22.9 merge kategori dipisah dari query read-only; hanya jalankan setelah backup/preview.
- Ground truth Q3/Q5 memakai versi final. Benchmark Step 23–25 mempertahankan pertanyaan, jawaban, dan model historis.
- experiments/q3_context_improvement_optional.cypher adalah ide perbaikan belum diuji; bukan hasil benchmark.
- Paket tidak membawa API key, password, atau URL instance privat.

Paket diperiksa secara statis: folder, pemisahan statement, parameter, pasangan soal/hasil, dan aritmetika token/skor. Tidak ada koneksi ke database atau OpenRouter pengguna untuk uji end-to-end ulang. Hasil dapat berbeda akibat data, plugin, routing model dan randomness. Jalankan query di salinan database dan bandingkan validasi; keberhasilan hasil historis bukan verifikasi eksekusi paket baru.

Laporan formal final dan link video demo membutuhkan tahap 28–29; laporan lama dengan ID komunitas berbeda tidak disertakan. Tambahkan PDF final setelah selesai, commit, dan ambil 7 karakter hash final untuk template luaran tugas.
