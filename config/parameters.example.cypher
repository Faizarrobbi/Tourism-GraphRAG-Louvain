// Neo4j Desktop Query client commands, bukan server-side Cypher.
// Salin dan jalankan SATU PER SATU setelah menghapus awalan //.
// Key asli hanya di sesi lokal; jangan screenshot output :param atau unggah key.
// :param apiKey => 'REPLACE_WITH_YOUR_LOCAL_OPENROUTER_KEY'
// :param judgeModel => 'nvidia/nemotron-3.5-lightning:free'
// :param testId => 'Q1'

// Step 16 / 20 — PREFERENCE
// :param searchMode => 'preference'
// :param question => 'Rekomendasikan 5 wisata alam murah di Bandung.'
// :param location => 'Bandung'
// :param category => 'Cagar Alam'
// :param maxPrice => 50000
// :param minRating => 4.5
// :param referencePlace => null
// :param communityName => null
// :param resultLimit => 5

// Step 17 / 20 — SIMILARITY
// :param searchMode => 'similarity'
// :param question => 'Rekomendasikan 5 destinasi yang mirip dengan Monumen Nasional dan jelaskan alasannya.'
// :param location => null
// :param category => null
// :param maxPrice => null
// :param minRating => null
// :param referencePlace => 'Monumen Nasional'
// :param communityName => null
// :param resultLimit => 5

// Step 18 / 20 — COMMUNITY
// :param searchMode => 'community'
// :param question => 'Rekomendasikan 5 destinasi terbaik dari komunitas Wisata Bahari dan jelaskan daya tariknya.'
// :param location => null
// :param category => null
// :param maxPrice => null
// :param minRating => null
// :param referencePlace => null
// :param communityName => 'Wisata Bahari'
// :param resultLimit => 5

// Step 19 / 20 — GLOBAL
// :param searchMode => 'global'
// :param question => 'Jelaskan karakteristik seluruh komunitas wisata yang tersedia. Bandingkan berdasarkan jumlah destinasi, harga, dan rating. Komunitas mana yang paling terjangkau dan memiliki rating tertinggi?'
// :param location => null
// :param category => null
// :param maxPrice => null
// :param minRating => null
// :param referencePlace => null
// :param communityName => null
// :param resultLimit => 5

// Step 23-25 — Pilih satu testId per pengujian.
// :param testId => 'Q1'
// :param testId => 'Q2'
// :param testId => 'Q3'
// :param testId => 'Q4'
// :param testId => 'Q5'
