# Evaluasi final — Step 29.1

Hasil ini melengkapi eksperimen historis 24 Desember 2026. Tidak ada panggilan API baru atau perubahan pada jawaban, ground truth, skor judge, maupun angka token. Input berada pada `evaluation/evaluation_results.csv`, `evaluation/judge_scores.csv`, `evaluation/token_usage.csv`, serta `evaluation/judge_rationales.json` (alasan asli judge dari hasil Q1–Q5, dipetakan kembali sesuai konfigurasi A/B).

## Reproduksi offline

Dari root repository:

```bash
python evaluation/compute_exact_match.py
```

Python 3 standard library saja. Skrip menghasilkan:

- `results/per_question.csv`: 10 baris (5 pertanyaan × 2 konfigurasi) berisi ID, skenario, pertanyaan, jawaban emas, jawaban asli model, normalisasi, EM, vonis dan alasan judge, catatan analisis, serta token generator.
- `results/metric_summary.csv`: EM dan Accuracy (judge).
- `results/token_comparison.csv`: input, output, total dan selisih token tiap pertanyaan, rata-rata, total.

CSV disimpan UTF-8 dengan BOM agar dapat dibuka pada Excel dan tetap kompatibel dengan pembacaan `utf-8-sig`.

## Metrik

EM membandingkan seluruh jawaban model dengan satu jawaban emas yang telah ditetapkan untuk setiap pertanyaan. Normalisasi mengikuti praktik SQuAD (Rajpurkar et al., 2016): huruf kecil, hapus tanda baca (termasuk tanda baca Unicode dan simbol ASCII), hapus artikel bahasa Inggris a/an/the, rapikan spasi. Tidak dilakukan ekstraksi jawaban pendek atau perubahan gold setelah melihat prediksi.

EM baseline = 0/5 (0%), GraphRAG = 0/5 (0%). Jawaban dalam kalimat atau daftar dengan tambahan konteks tidak identik secara literal dengan gold. Accuracy judge baseline = 2/5 (40%), GraphRAG = 5/5 (100%). Skor asli 1/0 dipetakan menjadi benar/salah, tanpa penilaian ulang. Judge menilai berdasarkan jawaban emas yang diberikan kepadanya, bukan konteks yang pernah dilihat generator; tiga abstention baseline tetap bernilai 0 karena tidak menjawab, bukan karena melakukan halusinasi. Q3 GraphRAG memperoleh skor judge 1 tetapi masih memiliki asumsi kategori acuan karena entri referensi tidak disertakan dalam konteks retrieval.

Overhead token = (total GraphRAG - total baseline) / total baseline × 100%. Baris rata-rata menggunakan selisih kedua rata-rata total token (ekuivalen dengan overhead agregat), bukan rata-rata aritmetika persentase per pertanyaan. Angka negatif berarti pengurangan token. Total baseline 9.528; GraphRAG 3.604; overhead -62,17%. Q5 mengalami kenaikan token 101,26%. Token judge terpisah dan tidak dimasukkan. Data penggunaan token generator mencakup prompt dan completion yang dilaporkan API.

Hasil bersifat indikatif untuk lima pertanyaan tetap. Tidak ada klaim signifikansi statistik atau akurasi universal. Model generator dan temperatur sama untuk kedua konfigurasi; model judge berbeda. Urutan A/B dipertukarkan secara bergantian sebagaimana tercatat pada `evaluation/judge_scores.csv`; tidak diklaim sebagai randomisasi independen. Penilaian menggunakan skor biner dengan alasan dalam objek JSON pasangan, kemudian dipetakan ke label verdict pada CSV. Keterangan ini menjaga hasil historis tanpa mengubah prosedur yang benar-benar dijalankan.
