// Step 25.4-25.8 | Evaluasi jawaban HISTORIS. Q1: jalankan blok pertama; Q2-Q5: set testId dan jalankan blok kedua. A/B diacak bergantian, pilih model judge yang sama dan jangan menilai response error. Nilai accuracy saja; bukan evaluasi groundedness.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 25.4 - Evaluasi Q1
CYPHER 5
WITH
  'Q1' AS questionId,
  'Di kota mana Monumen Nasional berada?' AS question,
  'Jakarta' AS groundTruth,
  'Monumen Nasional (Monas) berada di Jakarta.' AS answerA,
  'Monumen Nasional berada di Jakarta.' AS answerB

CALL apoc.load.jsonParams(
   'https://openrouter.ai/api/v1/chat/completions',
   {
      method: 'POST',
      Authorization: 'Bearer ' + $apiKey,
      `Content-Type`: 'application/json'
   },
   apoc.convert.toJson({
      model: $judgeModel,
      temperature: 0,
      messages: [
         {
            role: 'system',
            content: 'Kamu adalah evaluator independen. Nilai jawaban A dan B secara terpisah berdasarkan pertanyaan dan ground truth. Skor 1 jika sepenuhnya benar, 0.5 jika benar sebagian, dan 0 jika salah atau tidak terjawab. Bedakan jawaban salah dengan jawaban tidak terjawab. Jangan memberikan nilai berdasarkan panjang atau gaya jawaban. Berikan skor dan alasan untuk masing-masing jawaban dalam format JSON.'
         },
         {
            role: 'user',
            content: apoc.convert.toJson({
               question: question,
               groundTruth: groundTruth,
               answerA: answerA,
               answerB: answerB
            })
         }
      ]
   })
) YIELD value

RETURN questionId,
   question,

    groundTruth,
    answerA,
    answerB,
    value.model AS judgeModel,
    value.choices[0].message.content AS evaluation,
    value.usage AS tokenUsage,
    value.error AS apiError;

// Step 25.5 - Evaluasi Q2–Q5
CYPHER 5
WITH [
   {
      id: 'Q2',
      question: 'Monumen Nasional termasuk kategori wisata apa?',
      gold: 'Budaya',
      baseline: 'Monumen Nasional termasuk kategori wisata budaya.',
      graph: 'Monumen Nasional termasuk kategori **Budaya** berdasarkan konteks dataset.'
   },
   {
      id: 'Q3',
      question: 'Apa lima destinasi wisata dengan kategori yang sama dengan Monumen Nasional dan rating tertinggi, selain Monumen Nasional? Jika rating sama, urutkan berdasarkan harga terendah lalu nama secara alfabetis.',
      gold: 'Freedom Library (5.0), Kauman Pakualaman Yogyakarta (5.0), Galeri Indonesia Kaya (4.8), Balai Kota Surabaya (4.7), Jalan Braga (4.7).',
      baseline: 'Saya memerlukan dataset/konteks yang berisi kolom kategori, rating, dan harga untuk menentukan lima destinasi tersebut. Tanpa dataset, informasi tidak dapat dipastikan.',
      graph: 'Dataset tidak memuat entri “Monumen Nasional”, sehingga kategori Monumen Nasional tidak dapat dipastikan dari konteks.\n\nJika diasumsikan kategori yang sama adalah “Budaya” (semua entri dataset berkategori Budaya), maka lima destinasi dengan rating tertinggi, selain Monumen Nasional, adalah:\n\n1. Freedom Library (rating 5.0)\n2. Kauman Pakualaman Yogyakarta (rating 5.0)\n3. Galeri Indonesia Kaya (rating 4.8)\n4. Balai Kota Surabaya (rating 4.7)\n5. Jalan Braga (rating 4.7)'
   },
   {
      id: 'Q4',
      question: 'Kota apa saja yang memiliki destinasi dengan skor similarity 7 terhadap Monumen Nasional, dan berapa jumlahnya per kota?',
      gold: 'Jakarta, 29 destinasi.',
      baseline: 'Informasi tidak dapat dipastikan. Dataset/konteks yang memuat skor similarity 7 terhadap Monumen Nasional tidak diberikan, sehingga kota mana pun dan jumlahnya per kota tidak dapat ditentukan.',
      graph: 'Berdasarkan dataset, hanya **Jakarta** yang memiliki skor similarity **7**. Jumlah destinasi untuk Jakarta adalah **29**.'
   },
   {
      id: 'Q5',
      question: 'Komunitas wisata manakah yang memiliki rata-rata harga tiket terendah dan rata-rata rating tertinggi? Sebutkan nilainya.',
      gold: 'Wisata Religi. Rata-rata harga tiket terendah Rp588.24 dan rata-rata rating tertinggi 4.71.',
      baseline: 'Tidak dapat ditentukan dari informasi yang diberikan. Tidak ada konteks dataset yang menyertakan rata-rata harga tiket dan rata-rata rating untuk komunitas wisata. Silakan berikan datasetnya.',
      graph: 'Komunitas yang memiliki rata-rata harga tiket terendah dan rata-rata rating tertinggi adalah **Wisata Religi**. Nilainya: rata-rata harga tiket terendah = **588.24**, rata-rata rating tertinggi = **4.71**.'
   }
] AS tests

UNWIND tests AS test

WITH test
WHERE test.id = $testId

WITH test,
 CASE
   WHEN test.id IN ['Q2', 'Q4']
   THEN test.graph
   ELSE test.baseline
 END AS answerA,

  CASE
    WHEN test.id IN ['Q2', 'Q4']
    THEN test.baseline
    ELSE test.graph
  END AS answerB

CALL apoc.load.jsonParams(
   'https://openrouter.ai/api/v1/chat/completions',
   {
      method: 'POST',
      Authorization: 'Bearer ' + $apiKey,
      `Content-Type`: 'application/json'
   },
   apoc.convert.toJson({
      model: $judgeModel,
      temperature: 0,
      messages: [
         {
            role: 'system',
            content: 'Kamu adalah evaluator independen. Nilai jawaban A dan B secara terpisah berdasarkan pertanyaan dan ground truth. Skor 1 jika sepenuhnya benar, 0.5 jika benar sebagian, dan 0 jika salah atau tidak terjawab. Bedakan jawaban salah dengan jawaban tidak terjawab. Jangan memberikan nilai berdasarkan panjang atau gaya jawaban. Berikan skor dan alasan untuk masing-masing jawaban dalam format JSON.'
         },
         {
            role: 'user',
            content: apoc.convert.toJson({
               question: test.question,
               groundTruth: test.gold,
               answerA: answerA,
               answerB: answerB
            })
         }
      ]
   })
) YIELD value

RETURN test.id AS questionId,

     test.question AS question,
     test.gold AS groundTruth,
     CASE
        WHEN test.id IN ['Q2', 'Q4']
        THEN 'GraphRAG'
        ELSE 'Baseline'
     END AS methodA,
     answerA,
     CASE
        WHEN test.id IN ['Q2', 'Q4']
        THEN 'Baseline'
        ELSE 'GraphRAG'
     END AS methodB,
     answerB,
     value.model AS judgeModel,
     value.choices[0].message.content AS evaluation,
     value.usage AS tokenUsage,
     value.error AS apiError;
