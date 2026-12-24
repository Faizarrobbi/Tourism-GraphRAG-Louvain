// Graph catalog adalah in-memory; drop hanya projection yang dibutuhkan, bukan data database.
// Jalankan list dahulu dan pastikan nama yang ingin diganti.
CALL gds.graph.list()
YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;

// Un-comment SATU nama yang ingin dihapus dari katalog bila projection lama ada.
// CALL gds.graph.drop('tourismGraphV2') YIELD graphName RETURN graphName;
// CALL gds.graph.drop('tourismGraphV3') YIELD graphName RETURN graphName;
// CALL gds.graph.drop('tourismEvaluationGraph') YIELD graphName RETURN graphName;
