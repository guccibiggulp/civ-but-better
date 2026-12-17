INSERT INTO Maps(Domain,File,Name,Description,Image,SortIndex)
VALUES ('StandardMaps','EBGContinents.lua','EBG Continents','Continents with oil restricted to dense rainforest and desert.','Map_Continents',11);
CREATE TEMP TABLE EBGParams AS SELECT * FROM Parameters WHERE Key1='Map' AND Key2='Continents.lua';
UPDATE EBGParams SET Key2='EBGContinents.lua';
INSERT INTO Parameters SELECT * FROM EBGParams;
DROP TABLE EBGParams;
