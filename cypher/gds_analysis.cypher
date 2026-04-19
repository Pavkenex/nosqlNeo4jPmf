// Neo4j Graph Data Science analiza za Formula 1 bazu
// ---------------------------------------------------
// Ideja ovog fajla je da pokrije cetiri trazene oblasti:
// 1. centralnost
// 2. detekcija zajednica
// 3. slicnost
// 4. povezanost / najkraci putevi
//
// Upiti koriste stream mode, sto znaci da algoritmi samo vracaju rezultate.
// Ne upisuju nove property vrednosti u bazu.
//
// Predlozena istrazivacka pitanja:
// - Koji vozaci su najcentralniji u istoriji trka?
// - Koji vozaci i konstruktori prirodno formiraju zajednice?
// - Koji vozaci imaju slicne karijere po stazama na kojima su vozili?
// - Koliko su dva vozaca povezana preko zajednickih trka?

// ---------------------------------------------------
// 0. Provera da li je GDS plugin dostupan
// ---------------------------------------------------

CALL gds.version()
YIELD version
RETURN version AS gds_version;

// ---------------------------------------------------
// 1. Brisanje prethodnih GDS projekcija, ako vec postoje
// ---------------------------------------------------
// Drugi argument false znaci: nemoj prijaviti gresku ako graf ne postoji.

CALL gds.graph.drop('f1DriverRaceGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;

CALL gds.graph.drop('f1DriverCircuitGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;

CALL gds.graph.drop('f1DriverConstructorGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;

// ---------------------------------------------------
// 2. Projekcija grafa vozac-trka
// ---------------------------------------------------
// Ovaj graf povezuje vozace sa trkama u kojima su ucestvovali.
// Koristan je za centralnost i najkrace puteve.

MATCH (d:Driver)-[:PARTICIPATED_IN]->(r:Race)
WITH gds.graph.project(
  'f1DriverRaceGraph',
  d,
  r,
  {},
  {undirectedRelationshipTypes: ['*']}
) AS g
RETURN g.graphName AS graph,
       g.nodeCount AS nodes,
       g.relationshipCount AS relationships;

// ---------------------------------------------------
// 3. Projekcija grafa vozac-staza
// ---------------------------------------------------
// Ovaj graf povezuje vozace sa stazama na kojima su vozili.
// Koristan je za slicnost vozaca po karijeri/stazama.

MATCH (d:Driver)-[:PARTICIPATED_IN]->(r:Race)-[:HELD_AT]->(c:Circuit)
WITH DISTINCT d, c
WITH gds.graph.project(
  'f1DriverCircuitGraph',
  d,
  c,
  {},
  {undirectedRelationshipTypes: ['*']}
) AS g
RETURN g.graphName AS graph,
       g.nodeCount AS nodes,
       g.relationshipCount AS relationships;

// ---------------------------------------------------
// 4. Projekcija grafa vozac-konstruktor
// ---------------------------------------------------
// Koristi constructorId sa PARTICIPATED_IN veze, jer je to vezano za konkretnu trku.
// Korisno je za zajednice vozaca i konstruktora.

MATCH (d:Driver)-[p:PARTICIPATED_IN]->(:Race)
MATCH (c:Constructor)
WHERE c.constructorId = p.constructorId
WITH DISTINCT d, c
WITH gds.graph.project(
  'f1DriverConstructorGraph',
  d,
  c,
  {},
  {undirectedRelationshipTypes: ['*']}
) AS g
RETURN g.graphName AS graph,
       g.nodeCount AS nodes,
       g.relationshipCount AS relationships;

// ---------------------------------------------------
// Q01: Degree centrality - vozaci sa najvise povezanosti sa trkama
// ---------------------------------------------------
// Tumacenje:
// Veci score znaci da je vozac ucestvovao u vise trka.
// Ovo je jednostavna mera "iskustva" ili prisustva u istoriji F1.

CALL gds.degree.stream('f1DriverRaceGraph')
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS n, score
WHERE n:Driver
RETURN n.forename + ' ' + n.surname AS driver,
       score AS race_connections
ORDER BY race_connections DESC
LIMIT 15;

// ---------------------------------------------------
// Q02: PageRank centrality - najuticajniji vozaci u mrezi vozac-trka
// ---------------------------------------------------
// Tumacenje:
// PageRank ne gleda samo broj veza, vec i vaznost cvorova sa kojima je vozac povezan.
// Vozaci koji su vozili mnogo trka u velikim/povezanim sezonama mogu imati veci score.

CALL gds.pageRank.stream('f1DriverRaceGraph', {
  maxIterations: 20,
  dampingFactor: 0.85
})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS n, score
WHERE n:Driver
RETURN n.forename + ' ' + n.surname AS driver,
       round(score * 10000) / 10000 AS page_rank
ORDER BY page_rank DESC
LIMIT 15;

// ---------------------------------------------------
// Q03: Najcentralnije trke po PageRank algoritmu
// ---------------------------------------------------
// Tumacenje:
// Trke sa vecim score-om su povezane sa mnogo vozaca,
// posebno ako su ti vozaci i sami veoma povezani kroz istoriju.

CALL gds.pageRank.stream('f1DriverRaceGraph', {
  maxIterations: 20,
  dampingFactor: 0.85
})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS n, score
WHERE n:Race
RETURN n.year AS year,
       n.name AS race,
       round(score * 10000) / 10000 AS page_rank
ORDER BY page_rank DESC
LIMIT 15;

// ---------------------------------------------------
// Q04: Louvain - zajednice vozaca i konstruktora
// ---------------------------------------------------
// Tumacenje:
// Isti communityId znaci da su vozaci i konstruktori gusto povezani.
// Zajednica moze predstavljati istorijske timske klastere, npr. vozace koji su vozili za iste timove.

CALL gds.louvain.stream('f1DriverConstructorGraph')
YIELD nodeId, communityId
WITH communityId, gds.util.asNode(nodeId) AS n
WITH communityId,
     [x IN collect(CASE WHEN n:Driver THEN n.forename + ' ' + n.surname ELSE NULL END)
      WHERE x IS NOT NULL][0..10] AS sample_drivers,
     [x IN collect(CASE WHEN n:Constructor THEN n.name ELSE NULL END)
      WHERE x IS NOT NULL][0..10] AS sample_constructors,
     count(n) AS community_size
RETURN communityId,
       community_size,
       sample_drivers,
       sample_constructors
ORDER BY community_size DESC
LIMIT 10;

// ---------------------------------------------------
// Q05: Weakly Connected Components - koliko odvojenih grupa postoji
// ---------------------------------------------------
// Tumacenje:
// Ako je jedna komponenta mnogo veca od ostalih, vecina vozaca i konstruktora je istorijski povezana.
// Male komponente mogu ukazivati na izolovane ili kratkotrajne timove/vozace.

CALL gds.wcc.stream('f1DriverConstructorGraph')
YIELD nodeId, componentId
WITH componentId, count(nodeId) AS component_size
RETURN componentId,
       component_size
ORDER BY component_size DESC
LIMIT 10;

// ---------------------------------------------------
// Q06: Node Similarity - slicni vozaci po stazama na kojima su vozili
// ---------------------------------------------------
// Tumacenje:
// Visoka slicnost znaci da su dva vozaca vozila na slicnom skupu staza.
// Ovo moze povezati vozace iz slicnih era ili sa slicnom duzinom karijere.

CALL gds.nodeSimilarity.stream('f1DriverCircuitGraph', {
  topK: 5,
  similarityCutoff: 0.30
})
YIELD node1, node2, similarity
WITH gds.util.asNode(node1) AS a,
     gds.util.asNode(node2) AS b,
     similarity
WHERE a:Driver
  AND b:Driver
RETURN a.forename + ' ' + a.surname AS driver_1,
       b.forename + ' ' + b.surname AS driver_2,
       round(similarity * 10000) / 10000 AS similarity
ORDER BY similarity DESC
LIMIT 20;

// ---------------------------------------------------
// Q07: Node Similarity - slicni konstruktori po vozacima
// ---------------------------------------------------
// Tumacenje:
// Dva konstruktora su slicna ako su kroz istoriju delili slican skup vozaca.
// Ovo moze otkriti timove sa povezanim istorijama ili cestim prelascima vozaca.

CALL gds.nodeSimilarity.stream('f1DriverConstructorGraph', {
  topK: 5,
  similarityCutoff: 0.10
})
YIELD node1, node2, similarity
WITH gds.util.asNode(node1) AS a,
     gds.util.asNode(node2) AS b,
     similarity
WHERE a:Constructor
  AND b:Constructor
RETURN a.name AS constructor_1,
       b.name AS constructor_2,
       round(similarity * 10000) / 10000 AS similarity
ORDER BY similarity DESC
LIMIT 20;

// ---------------------------------------------------
// Q08: Najkraci put izmedju dva vozaca kroz zajednicke trke
// ---------------------------------------------------
// Tumacenje:
// Ako je put kratak, vozaci su direktno ili indirektno povezani preko trka.
// Na primer, put Driver -> Race -> Driver znaci da su vozili istu trku.

MATCH (source:Driver {forename: 'Lewis', surname: 'Hamilton'})
MATCH (target:Driver {forename: 'Max', surname: 'Verstappen'})
CALL gds.shortestPath.dijkstra.stream('f1DriverRaceGraph', {
  sourceNode: source,
  targetNodes: target
})
YIELD totalCost, nodeIds
WITH totalCost,
     [nodeId IN nodeIds | gds.util.asNode(nodeId)] AS path_nodes
RETURN totalCost AS path_length,
       [n IN path_nodes |
        CASE
          WHEN n:Driver THEN n.forename + ' ' + n.surname
          WHEN n:Race THEN n.name + ' (' + toString(n.year) + ')'
          ELSE coalesce(n.name, 'Unknown')
        END] AS path;

// ---------------------------------------------------
// Q09: BFS - cvorovi blizu izabranog vozaca
// ---------------------------------------------------
// Tumacenje:
// BFS pokazuje koje trke i vozaci su dostupni iz pocetnog vozaca na maloj udaljenosti.
// maxDepth: 2 uglavnom znaci: vozac -> trka -> drugi vozaci iz tih trka.

MATCH (source:Driver {forename: 'Lewis', surname: 'Hamilton'})
CALL gds.bfs.stream('f1DriverRaceGraph', {
  sourceNode: source,
  maxDepth: 2
})
YIELD nodeIds
WITH [nodeId IN nodeIds | gds.util.asNode(nodeId)] AS visited_nodes
UNWIND visited_nodes AS n
RETURN
  CASE
    WHEN n:Driver THEN 'Driver'
    WHEN n:Race THEN 'Race'
    ELSE 'Other'
  END AS node_type,
  CASE
    WHEN n:Driver THEN n.forename + ' ' + n.surname
    WHEN n:Race THEN n.name + ' (' + toString(n.year) + ')'
    ELSE coalesce(n.name, 'Unknown')
  END AS node_name
ORDER BY node_type, node_name
LIMIT 50;

// ---------------------------------------------------
// Q10: Kombinovana interpretacija zajednica
// ---------------------------------------------------
// Tumacenje:
// Ovaj upit spaja Louvain rezultate sa brojem vozaca i konstruktora po zajednici.
// Korisno je za zakljucak u projektu, jer daje "profil" svake zajednice.

CALL gds.louvain.stream('f1DriverConstructorGraph')
YIELD nodeId, communityId
WITH communityId, gds.util.asNode(nodeId) AS n
WITH communityId,
     count(CASE WHEN n:Driver THEN 1 END) AS drivers,
     count(CASE WHEN n:Constructor THEN 1 END) AS constructors,
     [x IN collect(CASE WHEN n:Constructor THEN n.name ELSE NULL END)
      WHERE x IS NOT NULL][0..5] AS example_constructors
RETURN communityId,
       drivers,
       constructors,
       drivers + constructors AS total_nodes,
       example_constructors
ORDER BY total_nodes DESC
LIMIT 10;

// ---------------------------------------------------
// 11. Ciscenje GDS projekcija posle analize
// ---------------------------------------------------
// Pokreni ovaj deo tek kada zavrsis sa svim algoritmima.

CALL gds.graph.drop('f1DriverRaceGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;

CALL gds.graph.drop('f1DriverCircuitGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;

CALL gds.graph.drop('f1DriverConstructorGraph', false)
YIELD graphName
RETURN graphName AS dropped_graph;
