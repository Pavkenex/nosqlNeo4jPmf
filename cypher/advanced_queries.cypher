// Kompleksniji Formula 1 Neo4j upiti
// Stil je slican primerima sa projekta: Q01, Q02...
// Upiti koriste WITH, OPTIONAL MATCH, CASE, collect, mape i podupite.
// I dalje su namerno napisani jednostavno, da budu pogodni za ucenje.

// Q01: Top 3 vozaca po poenima u izabranoj sezoni
MATCH (s:Season)
WHERE s.year = 2023
CALL {
  WITH s
  MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)-[:PART_OF]->(s)
  WITH d, sum(p.points) AS points
  ORDER BY points DESC
  LIMIT 3
  RETURN d.forename + ' ' + d.surname AS driver,
         points
}
RETURN s.year AS season,
       collect({driver: driver, points: points}) AS top_drivers;

// Q02: Top 3 konstruktora po podijumima u izabranoj sezoni
MATCH (s:Season)
WHERE s.year = 2023
CALL {
  WITH s
  MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)-[:PART_OF]->(s)
  MATCH (c:Constructor)
  WHERE c.constructorId = p.constructorId
    AND p.positionOrder <= 3
  WITH c, count(p) AS podiums
  ORDER BY podiums DESC
  LIMIT 3
  RETURN c.name AS constructor,
         podiums
}
RETURN s.year AS season,
       collect({constructor: constructor, podiums: podiums}) AS constructor_podium;

// Q03: Pregled trka u sezoni: staza, pobednik i pol pozicija
MATCH (r:Race)-[:HELD_AT]->(c:Circuit)
WHERE r.year = 2023
OPTIONAL MATCH (winner:Driver)-[p:PARTICIPATED_IN]->(r)
WHERE p.positionOrder = 1
OPTIONAL MATCH (pole:Driver)-[q:QUALIFIED_IN]->(r)
WHERE q.position = 1
RETURN r.round AS round,
       r.name AS race,
       c.name AS circuit,
       head(collect(DISTINCT winner.forename + ' ' + winner.surname)) AS winner,
       head(collect(DISTINCT pole.forename + ' ' + pole.surname)) AS pole_sitter
ORDER BY round;

// Q04: Vozaci koji su najvise napredovali u trkama
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
WHERE p.grid > 0
  AND p.positionOrder IS NOT NULL
WITH d,
     r,
     p.grid AS start_position,
     p.positionOrder AS finish_position,
     p.grid - p.positionOrder AS places_gained
WHERE places_gained > 0
ORDER BY places_gained DESC
WITH d,
     sum(places_gained) AS total_places_gained,
     collect({
       race: r.name,
       year: r.year,
       started: start_position,
       finished: finish_position,
       gained: places_gained
     })[0..5] AS best_examples
RETURN d.forename + ' ' + d.surname AS driver,
       total_places_gained,
       best_examples
ORDER BY total_places_gained DESC
LIMIT 15;

// Q05: Vozaci sa najvise DNF rezultata, grupisano po razlogu
// DNF ovde znaci da status nije "Finished" i nije rezultat tipa "+1 Lap".
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
MATCH (s:Status)
WHERE s.statusId = p.statusId
  AND s.status <> 'Finished'
  AND NOT s.status CONTAINS 'Lap'
WITH d, s.status AS status, count(r) AS times
ORDER BY times DESC
WITH d,
     sum(times) AS dnf_count,
     collect({status: status, times: times}) AS statuses
RETURN d.forename + ' ' + d.surname AS driver,
       dnf_count,
       statuses
ORDER BY dnf_count DESC
LIMIT 20;

// Q06: Poredjenje timskih kolega u istoj trci
MATCH (d1:Driver)-[p1:PARTICIPATED_IN]->(r:Race)<-[p2:PARTICIPATED_IN]-(d2:Driver)
MATCH (c:Constructor)
WHERE c.constructorId = p1.constructorId
  AND p1.constructorId = p2.constructorId
  AND d1.driverId < d2.driverId
  AND p1.positionOrder IS NOT NULL
  AND p2.positionOrder IS NOT NULL
WITH r, c, d1, d2, p1, p2,
     CASE
       WHEN p1.positionOrder < p2.positionOrder THEN d1.forename + ' ' + d1.surname
       ELSE d2.forename + ' ' + d2.surname
     END AS better_driver
RETURN r.year AS year,
       r.name AS race,
       c.name AS constructor,
       d1.forename + ' ' + d1.surname AS driver1,
       p1.positionOrder AS driver1_finish,
       d2.forename + ' ' + d2.surname AS driver2,
       p2.positionOrder AS driver2_finish,
       better_driver,
       abs(p1.positionOrder - p2.positionOrder) AS gap
ORDER BY gap DESC
LIMIT 20;

// Q07: Prosecna startna i zavrsna pozicija po konstruktoru
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
MATCH (c:Constructor)
WHERE c.constructorId = p.constructorId
  AND p.grid > 0
  AND p.positionOrder IS NOT NULL
WITH c,
     count(p) AS race_entries,
     avg(p.grid) AS avg_start,
     avg(p.positionOrder) AS avg_finish
RETURN c.name AS constructor,
       race_entries,
       round(avg_start * 100) / 100 AS average_start,
       round(avg_finish * 100) / 100 AS average_finish
ORDER BY average_finish ASC
LIMIT 15;

// Q08: Najuspesniji vozaci po stazi, top 3 pobednika za svaku stazu
MATCH (c:Circuit)
CALL {
  WITH c
  MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)-[:HELD_AT]->(c)
  WHERE p.positionOrder = 1
  WITH d, count(r) AS wins
  ORDER BY wins DESC
  LIMIT 3
  RETURN d.forename + ' ' + d.surname AS driver,
         wins
}
RETURN c.name AS circuit,
       c.country AS country,
       collect({driver: driver, wins: wins}) AS top_winners
ORDER BY circuit;

// Q09: Istorijat jedne sezone za izabranog vozaca
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
WHERE d.surname = 'Verstappen'
  AND r.year = 2023
WITH d, r, p
ORDER BY r.round
WITH d,
     sum(p.points) AS total_points,
     collect({
       round: r.round,
       race: r.name,
       grid: p.grid,
       finish: p.positionOrder,
       points: p.points
     }) AS season_journey
RETURN d.forename + ' ' + d.surname AS driver,
       total_points,
       season_journey;

// Q10: Konzistentnost vozaca u jednoj sezoni kroz top 10 rezultate
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
WHERE r.year = 2023
WITH d,
     count(r) AS races,
     sum(CASE WHEN p.positionOrder <= 10 THEN 1 ELSE 0 END) AS top_10_finishes
WHERE races > 0
RETURN d.forename + ' ' + d.surname AS driver,
       races,
       top_10_finishes,
       round((toFloat(top_10_finishes) / races) * 10000) / 100 AS top_10_percent
ORDER BY top_10_percent DESC, top_10_finishes DESC
LIMIT 20;

// Q11: Kvalifikacione performanse konstruktora u jednoj sezoni
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race)
MATCH (c:Constructor)
WHERE c.constructorId = q.constructorId
  AND r.year = 2023
  AND q.position IS NOT NULL
WITH c,
     count(q) AS qualifying_entries,
     avg(q.position) AS avg_qualifying_position,
     sum(CASE WHEN q.position = 1 THEN 1 ELSE 0 END) AS pole_positions
RETURN c.name AS constructor,
       qualifying_entries,
       round(avg_qualifying_position * 100) / 100 AS average_qualifying_position,
       pole_positions
ORDER BY average_qualifying_position ASC
LIMIT 10;

// Q12: Sampioni po sezonama na osnovu poslednje trke u sezoni
MATCH (s:Season)<-[:PART_OF]-(r:Race)
WITH s, max(r.round) AS final_round
MATCH (final_race:Race)-[:PART_OF]->(s)
WHERE final_race.round = final_round
MATCH (d:Driver)-[st:STANDING_AFTER_RACE]->(final_race)
WHERE st.position = 1
RETURN s.year AS season,
       final_race.name AS final_race,
       d.forename + ' ' + d.surname AS champion,
       st.points AS points,
       st.wins AS wins
ORDER BY season DESC
LIMIT 20;
