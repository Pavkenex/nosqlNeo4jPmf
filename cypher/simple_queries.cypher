// Simple Formula 1 Neo4j queries
// These queries use basic MATCH, WHERE, RETURN, ORDER BY, and LIMIT clauses.

// 1. Show all drivers
MATCH (d:Driver)
RETURN d.forename AS forename,
       d.surname AS surname,
       d.nationality AS nationality
LIMIT 20;

// 2. Find drivers from a specific nationality
MATCH (d:Driver)
WHERE d.nationality = 'British'
RETURN d.forename + ' ' + d.surname AS driver,
       d.nationality AS nationality
ORDER BY driver;

// 3. List all races in one season
MATCH (r:Race)-[:PART_OF]->(s:Season)
WHERE s.year = 2023
RETURN r.round AS round,
       r.name AS race,
       r.date AS date
ORDER BY r.round;

// 4. Show races and their circuits
MATCH (r:Race)-[:HELD_AT]->(c:Circuit)
RETURN r.name AS race,
       r.year AS year,
       c.name AS circuit,
       c.country AS country
ORDER BY r.year DESC
LIMIT 30;

// 5. Find all races held in a country
MATCH (r:Race)-[:HELD_AT]->(c:Circuit)
WHERE c.country = 'Italy'
RETURN r.name AS race,
       r.year AS year,
       c.name AS circuit
ORDER BY r.year DESC;

// 6. Find the winner of a specific race
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
WHERE r.year = 2023
  AND r.name = 'Monaco Grand Prix'
  AND p.positionOrder = 1
RETURN d.forename + ' ' + d.surname AS winner,
       r.name AS race,
       r.year AS year;

// 7. Show top 10 finishers in a race
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
WHERE r.year = 2023
  AND r.name = 'British Grand Prix'
RETURN p.positionOrder AS position,
       d.forename + ' ' + d.surname AS driver,
       p.points AS points
ORDER BY p.positionOrder
LIMIT 10;

// 8. Show drivers who drove for Ferrari
MATCH (d:Driver)-[:DROVE_FOR]->(c:Constructor)
WHERE c.name = 'Ferrari'
RETURN DISTINCT d.forename + ' ' + d.surname AS driver
ORDER BY driver;

// 9. Count how many races each driver entered
MATCH (d:Driver)-[:PARTICIPATED_IN]->(r:Race)
RETURN d.forename + ' ' + d.surname AS driver,
       count(r) AS races
ORDER BY races DESC
LIMIT 20;

// 10. Count how many races happened at each circuit
MATCH (r:Race)-[:HELD_AT]->(c:Circuit)
RETURN c.name AS circuit,
       c.country AS country,
       count(r) AS numberOfRaces
ORDER BY numberOfRaces DESC
LIMIT 20;

// 11. Show drivers with a specific finishing status
// Example: how many times each driver did not finish because of an accident
MATCH (d:Driver)-[p:PARTICIPATED_IN]->(r:Race)
MATCH (s:Status)
WHERE p.statusId = s.statusId
  AND s.status = 'Accident'
RETURN d.forename + ' ' + d.surname AS driver,
       s.status AS status,
       count(r) AS timesWithStatus
ORDER BY timesWithStatus DESC
LIMIT 20;

// 12. Find pole sitters in a season
MATCH (d:Driver)-[q:QUALIFIED_IN]->(r:Race)
WHERE r.year = 2023
  AND q.position = 1
RETURN r.name AS race,
       d.forename + ' ' + d.surname AS poleSitter
ORDER BY r.round;
