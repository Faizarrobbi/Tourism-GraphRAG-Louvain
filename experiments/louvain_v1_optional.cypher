// Eksperimen V1 historis (disusun dari dokumentasi awal, opsional).
// Hanya graph Place dan Category, tidak set communityIdV2 atau communityIdV3.
CALL gds.graph.project('tourismGraph', ['Place','Category'],
    {TYPE_OF:{orientation:'UNDIRECTED'}})
YIELD graphName, nodeCount, relationshipCount
RETURN *;

CALL gds.louvain.write('tourismGraph', {writeProperty:'communityId'})
YIELD communityCount, modularity, nodePropertiesWritten
RETURN *;
