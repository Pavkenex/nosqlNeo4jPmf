// NOTE: The following script syntax is valid for database version 5.0 and above.

:param {
  // Define the file path root and the individual file names required for loading.
  // https://neo4j.com/docs/operations-manual/current/configuration/file-locations/
  file_path_root: 'file:///', // Change this to the folder your script can access the files at.
  file_0: 'constructors.csv',
  file_1: 'circuits.csv',
  file_2: 'drivers.csv',
  file_3: 'races.csv',
  file_4: 'seasons.csv',
  file_5: 'status.csv',
  file_6: 'results.csv',
  file_7: 'qualifying.csv',
  file_8: 'sprint_results.csv',
  file_9: 'driver_standings.csv',
  file_10: 'constructor_standings.csv',
  file_11: 'constructor_results.csv'
};

// CONSTRAINT creation
// -------------------
//
// Create node constraints, ensuring no duplicates for the given node label and ID property exist in the database. This also ensures no duplicates are introduced in future.
//
CREATE CONSTRAINT `constructorId_Constructor_uniq` IF NOT EXISTS
FOR (n: `Constructor`)
REQUIRE (n.`constructorId`) IS UNIQUE;
CREATE CONSTRAINT `circuitId_Circuit_uniq` IF NOT EXISTS
FOR (n: `Circuit`)
REQUIRE (n.`circuitId`) IS UNIQUE;
CREATE CONSTRAINT `driverId_Driver_uniq` IF NOT EXISTS
FOR (n: `Driver`)
REQUIRE (n.`driverId`) IS UNIQUE;
CREATE CONSTRAINT `raceId_Race_uniq` IF NOT EXISTS
FOR (n: `Race`)
REQUIRE (n.`raceId`) IS UNIQUE;
CREATE CONSTRAINT `year_Season_uniq` IF NOT EXISTS
FOR (n: `Season`)
REQUIRE (n.`year`) IS UNIQUE;
CREATE CONSTRAINT `statusId_Status_uniq` IF NOT EXISTS
FOR (n: `Status`)
REQUIRE (n.`statusId`) IS UNIQUE;

:param {
  idsToSkip: []
};

// NODE load
// ---------
//
// Load nodes in batches, one node label at a time. Nodes will be created using a MERGE statement to ensure a node with the same label and ID property remains unique. Pre-existing nodes found by a MERGE statement will have their other properties set to the latest values encountered in a load file.
//
// NOTE: Any nodes with IDs in the 'idsToSkip' list parameter will not be loaded.
LOAD CSV WITH HEADERS FROM ($file_path_root + $file_0) AS row
WITH row
WHERE NOT row.`constructorId` IN $idsToSkip AND NOT toInteger(trim(row.`constructorId`)) IS NULL
CALL (row) {
  MERGE (n: `Constructor` { `constructorId`: toInteger(trim(row.`constructorId`)) })
  SET n.`constructorId` = toInteger(trim(row.`constructorId`))
  SET n.`constructorRef` = row.`constructorRef`
  SET n.`name` = row.`name`
  SET n.`nationality` = row.`nationality`
  SET n.`url` = row.`url`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_1) AS row
WITH row
WHERE NOT row.`circuitId` IN $idsToSkip AND NOT toInteger(trim(row.`circuitId`)) IS NULL
CALL (row) {
  MERGE (n: `Circuit` { `circuitId`: toInteger(trim(row.`circuitId`)) })
  SET n.`circuitId` = toInteger(trim(row.`circuitId`))
  SET n.`circuitRef` = row.`circuitRef`
  SET n.`name` = row.`name`
  SET n.`location` = row.`location`
  SET n.`country` = row.`country`
  SET n.`lat` = toFloat(trim(row.`lat`))
  SET n.`lng` = toFloat(trim(row.`lng`))
  SET n.`alt` = toInteger(trim(row.`alt`))
  SET n.`url` = row.`url`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_2) AS row
WITH row
WHERE NOT row.`driverId` IN $idsToSkip AND NOT toInteger(trim(row.`driverId`)) IS NULL
CALL (row) {
  MERGE (n: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  SET n.`driverId` = toInteger(trim(row.`driverId`))
  SET n.`driverRef` = row.`driverRef`
  SET n.`number` = row.`number`
  SET n.`code` = row.`code`
  SET n.`forename` = row.`forename`
  SET n.`surname` = row.`surname`
  // Your script contains the datetime datatype. Our app attempts to convert dates to ISO 8601 date format before passing them to the Cypher function.
  // This conversion cannot be done in a Cypher script load. Please ensure that your CSV file columns are in ISO 8601 date format to ensure equivalent loads.
  SET n.`dob` = datetime(row.`dob`)
  SET n.`nationality` = row.`nationality`
  SET n.`url` = row.`url`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_3) AS row
WITH row
WHERE NOT row.`raceId` IN $idsToSkip AND NOT toInteger(trim(row.`raceId`)) IS NULL
CALL (row) {
  MERGE (n: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  SET n.`raceId` = toInteger(trim(row.`raceId`))
  SET n.`year` = toInteger(trim(row.`year`))
  SET n.`round` = toInteger(trim(row.`round`))
  SET n.`circuitId` = toInteger(trim(row.`circuitId`))
  SET n.`name` = row.`name`
  // Your script contains the datetime datatype. Our app attempts to convert dates to ISO 8601 date format before passing them to the Cypher function.
  // This conversion cannot be done in a Cypher script load. Please ensure that your CSV file columns are in ISO 8601 date format to ensure equivalent loads.
  SET n.`date` = datetime(row.`date`)
  SET n.`time` = row.`time`
  SET n.`url` = row.`url`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_4) AS row
WITH row
WHERE NOT row.`year` IN $idsToSkip AND NOT toInteger(trim(row.`year`)) IS NULL
CALL (row) {
  MERGE (n: `Season` { `year`: toInteger(trim(row.`year`)) })
  SET n.`year` = toInteger(trim(row.`year`))
  SET n.`url` = row.`url`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_5) AS row
WITH row
WHERE NOT row.`statusId` IN $idsToSkip AND NOT toInteger(trim(row.`statusId`)) IS NULL
CALL (row) {
  MERGE (n: `Status` { `statusId`: toInteger(trim(row.`statusId`)) })
  SET n.`statusId` = toInteger(trim(row.`statusId`))
  SET n.`status` = row.`status`
} IN TRANSACTIONS OF 10000 ROWS;


// RELATIONSHIP load
// -----------------
//
// Load relationships in batches, one relationship type at a time. Relationships are created using a MERGE statement, meaning only one relationship of a given type will ever be created between a pair of nodes.
LOAD CSV WITH HEADERS FROM ($file_path_root + $file_6) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `PARTICIPATED_IN`]->(target)
  SET r.`resultId` = toInteger(trim(row.`resultId`))
  SET r.`constructorId` = toInteger(trim(row.`constructorId`))
  SET r.`number` = toInteger(trim(row.`number`))
  SET r.`grid` = toInteger(trim(row.`grid`))
  SET r.`position` = row.`position`
  SET r.`positionText` = row.`positionText`
  SET r.`positionOrder` = toInteger(trim(row.`positionOrder`))
  SET r.`points` = toInteger(trim(row.`points`))
  SET r.`laps` = toInteger(trim(row.`laps`))
  SET r.`time` = row.`time`
  SET r.`milliseconds` = row.`milliseconds`
  SET r.`fastestLap` = row.`fastestLap`
  SET r.`rank` = row.`rank`
  SET r.`fastestLapTime` = row.`fastestLapTime`
  SET r.`fastestLapSpeed` = row.`fastestLapSpeed`
  SET r.`statusId` = toInteger(trim(row.`statusId`))
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_3) AS row
WITH row 
CALL (row) {
  MATCH (source: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MATCH (target: `Circuit` { `circuitId`: toInteger(trim(row.`circuitId`)) })
  MERGE (source)-[r: `HELD_AT`]->(target)
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_3) AS row
WITH row 
CALL (row) {
  MATCH (source: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MATCH (target: `Season` { `year`: toInteger(trim(row.`year`)) })
  MERGE (source)-[r: `PART_OF`]->(target)
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_6) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Constructor` { `constructorId`: toInteger(trim(row.`constructorId`)) })
  MERGE (source)-[r: `DROVE_FOR`]->(target)
  SET r.`raceId` = toInteger(trim(row.`raceId`))
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_6) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Status` { `statusId`: toInteger(trim(row.`statusId`)) })
  MERGE (source)-[r: `FINISHED_WITH_STATUS`]->(target)
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_7) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `QUALIFIED_IN`]->(target)
  SET r.`qualifyId` = toInteger(trim(row.`qualifyId`))
  SET r.`constructorId` = toInteger(trim(row.`constructorId`))
  SET r.`number` = toInteger(trim(row.`number`))
  SET r.`position` = toInteger(trim(row.`position`))
  SET r.`q1` = row.`q1`
  SET r.`q2` = row.`q2`
  SET r.`q3` = row.`q3`
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_8) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `PARTICIPATED_IN_SPRINT`]->(target)
  SET r.`resultId` = toInteger(trim(row.`resultId`))
  SET r.`constructorId` = toInteger(trim(row.`constructorId`))
  SET r.`number` = toInteger(trim(row.`number`))
  SET r.`grid` = toInteger(trim(row.`grid`))
  SET r.`position` = row.`position`
  SET r.`positionText` = row.`positionText`
  SET r.`positionOrder` = toInteger(trim(row.`positionOrder`))
  SET r.`points` = toInteger(trim(row.`points`))
  SET r.`laps` = toInteger(trim(row.`laps`))
  SET r.`time` = row.`time`
  SET r.`milliseconds` = row.`milliseconds`
  SET r.`fastestLap` = row.`fastestLap`
  SET r.`fastestLapTime` = row.`fastestLapTime`
  SET r.`statusId` = toInteger(trim(row.`statusId`))
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_9) AS row
WITH row 
CALL (row) {
  MATCH (source: `Driver` { `driverId`: toInteger(trim(row.`driverId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `STANDING_AFTER_RACE`]->(target)
  SET r.`points` = toInteger(trim(row.`points`))
  SET r.`position` = toInteger(trim(row.`position`))
  SET r.`positionText` = toInteger(trim(row.`positionText`))
  SET r.`wins` = toInteger(trim(row.`wins`))
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_10) AS row
WITH row 
CALL (row) {
  MATCH (source: `Constructor` { `constructorId`: toInteger(trim(row.`constructorId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `STANDING_AFTER_RACE`]->(target)
  SET r.`constructorStandingsId` = toInteger(trim(row.`constructorStandingsId`))
  SET r.`points` = toInteger(trim(row.`points`))
  SET r.`position` = toInteger(trim(row.`position`))
  SET r.`positionText` = toInteger(trim(row.`positionText`))
  SET r.`wins` = toInteger(trim(row.`wins`))
} IN TRANSACTIONS OF 10000 ROWS;

LOAD CSV WITH HEADERS FROM ($file_path_root + $file_11) AS row
WITH row 
CALL (row) {
  MATCH (source: `Constructor` { `constructorId`: toInteger(trim(row.`constructorId`)) })
  MATCH (target: `Race` { `raceId`: toInteger(trim(row.`raceId`)) })
  MERGE (source)-[r: `SCORED_IN`]->(target)
  SET r.`constructorResultsId` = toInteger(trim(row.`constructorResultsId`))
  SET r.`points` = toInteger(trim(row.`points`))
  SET r.`status` = row.`status`
} IN TRANSACTIONS OF 10000 ROWS;
