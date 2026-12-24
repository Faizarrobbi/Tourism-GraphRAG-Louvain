// Step 23.2-23.6 | Baseline untuk Q1-Q5. Set testId Q1...Q5. Tidak mengambil data Neo4j atau mengirim gold ke generator.
// Jalankan setiap statement yang diakhiri ; secara terpisah di Neo4j Query.
// Lihat README.md untuk prasyarat dan urutan.

// Step 23.2 - Baseline LLM Q1
CYPHER 5
WITH [
   {id: 'Q1', question: 'Di kota mana Monumen Nasional berada?'},
   {id: 'Q2', question: 'Monumen Nasional termasuk kategori wisata apa?'},
   {id: 'Q3', question: 'Apa lima destinasi wisata dengan kategori yang sama dengan Monumen Nasional dan rating tertinggi, selain Monumen Nasional? Jika rating sama, urutkan berdasarkan harga terendah lalu nama secara alfabetis.'},
   {id: 'Q4', question: 'Kota apa saja yang memiliki destinasi dengan skor similarity 7 terhadap Monumen Nasional, dan berapa jumlahnya per kota?'},
   {id: 'Q5', question: 'Komunitas wisata manakah yang memiliki rata-rata harga tiket terendah dan rata-rata rating tertinggi? Sebutkan nilainya.'}
] AS questions

UNWIND questions AS test

WITH test
WHERE test.id = $testId

CALL apoc.load.jsonParams(
 'https://openrouter.ai/api/v1/chat/completions',
 {
    method: 'POST',
    Authorization: 'Bearer ' + $apiKey,
    `Content-Type`: 'application/json'
 },
 apoc.convert.toJson({
    model: '~recursive/flint-latest:free',
    temperature: 0.2,

      messages: [
        {
           role: 'system',
           content: 'Jawab pertanyaan dalam bahasa Indonesia secara ringkas dan akurat. Jika konteks dataset diberikan, gunakan konteks tersebut sebagai acuan. Jika tidak diberikan, gunakan pengetahuan yang tersedia. Jangan mengarang fakta atau angka. Nyatakan jika informasi tidak dapat dipastikan.'
        },
        {
           role: 'user',
           content: test.question
        }
      ]
   })
) YIELD value

RETURN test.id AS questionId,
   test.question AS question,
   value.model AS model,
   value.choices[0].message.content AS answer,
   value.choices[0].finish_reason AS finishReason,
   value.usage AS tokenUsage,
   value.error AS apiError;
