-- Apply once after BBG. A shared technology is charged once.
CREATE TEMP TABLE EBG_Army AS SELECT UnitType,PrereqTech FROM Units
 WHERE (Combat>0 OR RangedCombat>0 OR Bombard>0 OR FormationClass='FORMATION_CLASS_SUPPORT')
 AND Cost>0 AND CanTrain=1 AND UnitType NOT LIKE 'UNIT_HERO_%';
UPDATE Technologies SET Cost=Cost*2 WHERE TechnologyType IN (SELECT PrereqTech FROM EBG_Army);
UPDATE Units SET Cost=CAST((Cost+1)/2 AS INTEGER) WHERE UnitType IN (SELECT UnitType FROM EBG_Army);
DROP TABLE EBG_Army;

DELETE FROM Resource_ValidTerrains WHERE ResourceType='RESOURCE_OIL';
DELETE FROM Resource_ValidFeatures WHERE ResourceType='RESOURCE_OIL';
INSERT INTO Resource_ValidTerrains VALUES ('RESOURCE_OIL','TERRAIN_DESERT');
INSERT INTO Resource_ValidFeatures VALUES ('RESOURCE_OIL','FEATURE_JUNGLE');
-- Retain GS habitats for crops, animals and sea life. Favor mineral belts.
DELETE FROM Resource_ValidTerrains WHERE ResourceType='RESOURCE_URANIUM' AND TerrainType NOT LIKE '%HILLS' AND TerrainType<>'TERRAIN_DESERT';
DELETE FROM Resource_ValidFeatures WHERE ResourceType='RESOURCE_URANIUM';
INSERT OR IGNORE INTO Resource_ValidTerrains VALUES ('RESOURCE_COAL','TERRAIN_TUNDRA_HILLS'),('RESOURCE_ALUMINUM','TERRAIN_PLAINS_HILLS');

-- One-use binary increments per era. No repeat attachment of a modifier ID.
WITH bits(n) AS (VALUES(1),(2),(4),(8),(16),(32),(64),(128),(256),(512),(1024),(2048),(4096))
INSERT INTO Modifiers(ModifierId,ModifierType)
SELECT 'EBG_STORE_'||Eras.ChronologyIndex||'_'||bits.n,'MODIFIER_PLAYER_ADJUST_RESOURCE_STOCKPILE_CAP' FROM Eras CROSS JOIN bits;
INSERT INTO ModifierArguments(ModifierId,Name,Value)
SELECT ModifierId,'Amount',substr(ModifierId,12+length(CAST(ChronologyIndex AS TEXT))) FROM Modifiers JOIN Eras
 ON instr(ModifierId,'EBG_STORE_'||ChronologyIndex||'_')=1;

-- Only the gameplay script decides the winner. Keep generic automatic checks false.
INSERT INTO Types(Type,Kind) VALUES('VICTORY_EBG_ECONOMIC','KIND_VICTORY');
INSERT INTO RequirementSets VALUES('EBG_MANUAL','REQUIREMENTSET_TEST_ALL');
-- A team-level game condition cannot be satisfied during normal play.
-- Only the synchronized gameplay countdown calls SetWinningTeam.
INSERT INTO Requirements(RequirementId,RequirementType) VALUES
('EBG_SCRIPT_ONLY','REQUIREMENT_GAME_TURN_ATLEAST');
INSERT INTO RequirementArguments(RequirementId,Name,Value) VALUES
('EBG_SCRIPT_ONLY','MinGameTurn',10000000);
INSERT INTO RequirementSetRequirements VALUES('EBG_MANUAL','EBG_SCRIPT_ONLY');
INSERT INTO Victories(VictoryType,Name,Blurb,RequirementSetId,RequiresMultipleTeams)
VALUES('VICTORY_EBG_ECONOMIC','Economic Victory','Your trade sustains the world.','EBG_MANUAL',1);
-- One point per unique trading partner, up to 64 major slots.
WITH RECURSIVE slots(i) AS (SELECT 0 UNION ALL SELECT i+1 FROM slots WHERE i<63)
INSERT INTO Modifiers(ModifierId,ModifierType)
 SELECT 'EBG_LEAD_1_'||i,'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION' FROM slots
 UNION ALL SELECT 'EBG_LEAD_2_'||i,'MODIFIER_PLAYER_ADJUST_TOURISM' FROM slots;
INSERT INTO ModifierArguments(ModifierId,Name,Value)
SELECT ModifierId,'Amount',1 FROM Modifiers WHERE instr(ModifierId,'EBG_LEAD_')=1;
-- Warm savanna ivory, upland coffee, river and marsh rice, dryland incense.
DELETE FROM Resource_ValidTerrains WHERE ResourceType='RESOURCE_IVORY' AND TerrainType='TERRAIN_DESERT';
INSERT OR IGNORE INTO Resource_ValidTerrains VALUES ('RESOURCE_IVORY','TERRAIN_GRASS'),('RESOURCE_COFFEE','TERRAIN_GRASS_HILLS'),('RESOURCE_OLIVES','TERRAIN_PLAINS_HILLS'),('RESOURCE_WINE','TERRAIN_GRASS_HILLS'),('RESOURCE_WINE','TERRAIN_PLAINS_HILLS');
INSERT OR IGNORE INTO Resource_ValidFeatures VALUES ('RESOURCE_RICE','FEATURE_FLOODPLAINS_GRASSLAND'),('RESOURCE_RICE','FEATURE_FLOODPLAINS_PLAINS');

-- BBG 7.5.0 adds these yield rows even when the optional wonders are absent.
DELETE FROM Feature_AdjacentYields
 WHERE FeatureType='FEATURE_GIBRALTAR' AND YieldType='YIELD_PRODUCTION'
 AND NOT EXISTS (SELECT 1 FROM Features WHERE FeatureType='FEATURE_GIBRALTAR');
DELETE FROM Feature_YieldChanges
 WHERE FeatureType='FEATURE_LAKE_VICTORIA' AND YieldType='YIELD_FOOD'
 AND NOT EXISTS (SELECT 1 FROM Features WHERE FeatureType='FEATURE_LAKE_VICTORIA');
