-- Continuous Civilization - town purchases of tagged buildings follow the personal Age, for every player (AI too).
-- EFFECT_ADJUST_TOWN_CAN_PURCHASE_TAGGED_CONSTRUCTIBLES (argument ConstructibleTag: CULTURE, GOLD, FORTIFICATION, ...)
-- lets a town buy every building of that tag, even one whose tech or civic is missing. Vanilla loads one Age's
-- buildings at a time, so that only reaches the current Age's buildings; here all Ages' buildings are loaded, so a town
-- could buy Modern buildings in Antiquity (seen: an Opera House before Urbanization). ui/cc-age-ui.js blocks that for
-- the local player only; this fixes it in the data, for everyone.
-- Users: leader and civ traits (Augustus; Carthage, England, Gaul, Joseon), owner = the player; town-focus projects,
-- attached to the town by EFFECT_ATTACH_MODIFIERS, owner = the town. A personal-Age set as the owner condition tests
-- the town's player in that case too (answered in game 2026-11-18, tests/cc-probes.js cityOwnerAge).
-- How: each such tag gets a copy per Age (CC_TP_<tag>_AQ / _EX / _MO) on the buildings of that Age (ageless and
-- Antiquity buildings, and anything without an Age, get _AQ). The original modifier now names the _AQ tag; two copies
-- name the _EX and _MO tags and are switched on in the player's personal Exploration and Modern. The new tags have no
-- Name, so the UI doesn't list them. The original tags stay on the buildings for everything else that reads them.

DROP TABLE IF EXISTS cc_tp_mods;
CREATE TABLE cc_tp_mods (ModifierId TEXT PRIMARY KEY, Tag TEXT);
INSERT INTO cc_tp_mods (ModifierId, Tag)
  SELECT m.ModifierId, a.Value FROM Modifiers m
  JOIN DynamicModifiers d ON d.ModifierType = m.ModifierType
  JOIN ModifierArguments a ON a.ModifierId = m.ModifierId AND a.Name = 'ConstructibleTag'
  WHERE d.EffectType = 'EFFECT_ADJUST_TOWN_CAN_PURCHASE_TAGGED_CONSTRUCTIBLES';

-- Buildings of each used tag, by vanilla Age. Constructibles.Age is Antiquity for everything by now (30-buildings.sql);
-- the vanilla Age is kept there as the tag CC_AGE_EXPLORATION / CC_AGE_MODERN (no tag = Antiquity).
DROP TABLE IF EXISTS cc_tp_types;
CREATE TABLE cc_tp_types (Type TEXT, Tag TEXT, AgeKey TEXT, PRIMARY KEY (Type, Tag));
INSERT OR IGNORE INTO cc_tp_types (Type, Tag, AgeKey)
  SELECT t.Type, t.Tag,
         CASE WHEN EXISTS (SELECT 1 FROM TypeTags a WHERE a.Type = t.Type AND a.Tag = 'CC_AGE_MODERN') THEN 'MO'
              WHEN EXISTS (SELECT 1 FROM TypeTags a WHERE a.Type = t.Type AND a.Tag = 'CC_AGE_EXPLORATION') THEN 'EX'
              ELSE 'AQ' END
  FROM TypeTags t
  WHERE t.Tag IN (SELECT Tag FROM cc_tp_mods);

-- Only tags that have later-Age buildings need splitting.
DELETE FROM cc_tp_mods WHERE Tag NOT IN (SELECT Tag FROM cc_tp_types WHERE AgeKey IN ('EX', 'MO'));

INSERT OR IGNORE INTO Tags (Tag, Category)
  SELECT DISTINCT 'CC_TP_' || t.Tag || '_' || t.AgeKey, 'CONSTRUCTIBLE_TAG'
  FROM cc_tp_types t WHERE t.Tag IN (SELECT Tag FROM cc_tp_mods);
INSERT OR IGNORE INTO TypeTags (Type, Tag)
  SELECT t.Type, 'CC_TP_' || t.Tag || '_' || t.AgeKey FROM cc_tp_types t WHERE t.Tag IN (SELECT Tag FROM cc_tp_mods);

-- The copies: one per later Age that has buildings of the tag.
DROP TABLE IF EXISTS cc_tp_copies;
CREATE TABLE cc_tp_copies (ModifierId TEXT, CopyId TEXT PRIMARY KEY, AgeKey TEXT, AgeSet TEXT, OwnerSet TEXT);
INSERT INTO cc_tp_copies (ModifierId, CopyId, AgeKey, AgeSet, OwnerSet)
  SELECT p.ModifierId, 'CC_TP_' || a.AgeKey || '_' || p.ModifierId, a.AgeKey, a.AgeSet,
         CASE WHEN m.OwnerRequirementSetId IS NULL THEN a.AgeSet ELSE 'CC_TP_' || a.AgeKey || '_' || p.ModifierId END
  FROM cc_tp_mods p JOIN Modifiers m ON m.ModifierId = p.ModifierId
  CROSS JOIN (SELECT 'EX' AS AgeKey, 'CC_REQSET_PERSONAL_AGE_EXPLORATION' AS AgeSet
              UNION ALL SELECT 'MO', 'CC_REQSET_PERSONAL_AGE_MODERN') a
  WHERE EXISTS (SELECT 1 FROM cc_tp_types t WHERE t.Tag = p.Tag AND t.AgeKey = a.AgeKey);

-- A copy whose original already has an owner condition gets "that condition AND the personal Age" (as in 81).
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
  SELECT c.CopyId, 'REQUIREMENTSET_TEST_ALL' FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId;
INSERT INTO Requirements (RequirementId, RequirementType)
  SELECT c.CopyId || '_ORIG', 'REQUIREMENT_REQUIREMENTSET_IS_MET' FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId
  UNION ALL
  SELECT c.CopyId || '_AGE', 'REQUIREMENT_REQUIREMENTSET_IS_MET' FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId;
INSERT INTO RequirementArguments (RequirementId, Name, Value)
  SELECT c.CopyId || '_ORIG', 'RequirementSetId', m.OwnerRequirementSetId
  FROM cc_tp_copies c JOIN Modifiers m ON m.ModifierId = c.ModifierId WHERE c.OwnerSet = c.CopyId
  UNION ALL
  SELECT c.CopyId || '_AGE', 'RequirementSetId', c.AgeSet FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
  SELECT c.CopyId, c.CopyId || '_ORIG' FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId
  UNION ALL
  SELECT c.CopyId, c.CopyId || '_AGE' FROM cc_tp_copies c WHERE c.OwnerSet = c.CopyId;

INSERT INTO Modifiers (ModifierId, ModifierType, RunOnce, NewOnly, Permanent, OwnerRequirementSetId,
                       SubjectRequirementSetId, OwnerStackLimit, SubjectStackLimit)
  SELECT c.CopyId, m.ModifierType, m.RunOnce, m.NewOnly, m.Permanent, c.OwnerSet,
         m.SubjectRequirementSetId, m.OwnerStackLimit, m.SubjectStackLimit
  FROM cc_tp_copies c JOIN Modifiers m ON m.ModifierId = c.ModifierId;
INSERT INTO ModifierArguments (ModifierId, Name, Value, Type, Extra, SecondExtra)
  SELECT c.CopyId, a.Name,
         CASE WHEN a.Name = 'ConstructibleTag' THEN 'CC_TP_' || a.Value || '_' || c.AgeKey ELSE a.Value END,
         a.Type, a.Extra, a.SecondExtra
  FROM cc_tp_copies c JOIN ModifierArguments a ON a.ModifierId = c.ModifierId;
-- Copies get no ModifierStrings, so tooltips don't list the ability three times.

-- The original now covers Antiquity and ageless buildings only.
UPDATE ModifierArguments SET Value = 'CC_TP_' || Value || '_AQ'
  WHERE Name = 'ConstructibleTag' AND ModifierId IN (SELECT ModifierId FROM cc_tp_mods);

-- Same attachments as the original: traits directly...
INSERT INTO TraitModifiers (TraitType, ModifierId)
  SELECT t.TraitType, c.CopyId FROM cc_tp_copies c JOIN TraitModifiers t ON t.ModifierId = c.ModifierId;
INSERT INTO ProjectModifiers (ProjectType, ModifierId)
  SELECT t.ProjectType, c.CopyId FROM cc_tp_copies c JOIN ProjectModifiers t ON t.ModifierId = c.ModifierId;
-- ...and the lists of EFFECT_ATTACH_MODIFIERS modifiers ("A, B, C"; town-focus projects). One copy pair is appended
-- per pass; a list names at most a handful of these, so eight passes are plenty.
DROP TABLE IF EXISTS cc_tp_attach;
CREATE TABLE cc_tp_attach (ModifierId TEXT PRIMARY KEY);
INSERT INTO cc_tp_attach (ModifierId)
  SELECT m.ModifierId FROM Modifiers m JOIN DynamicModifiers d ON d.ModifierType = m.ModifierType
  WHERE d.EffectType = 'EFFECT_ATTACH_MODIFIERS';
DROP TABLE IF EXISTS cc_tp_pairs;
CREATE TABLE cc_tp_pairs (ModifierId TEXT PRIMARY KEY, Ids TEXT);
INSERT INTO cc_tp_pairs (ModifierId, Ids)
  SELECT ModifierId, GROUP_CONCAT(CopyId, ', ') FROM cc_tp_copies GROUP BY ModifierId;
-- norm(list) = ',A,B,C,' (spaces removed), so a whole id is found with INSTR (LIKE would treat '_' as a wildcard).
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
UPDATE ModifierArguments SET Value = Value || ', ' || (
    SELECT p.Ids FROM cc_tp_pairs p
    WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
      AND INSTR(ModifierArguments.Value, p.Ids) = 0
    ORDER BY p.ModifierId LIMIT 1)
  WHERE Name = 'ModifierId' AND ModifierId IN (SELECT ModifierId FROM cc_tp_attach)
    AND EXISTS (SELECT 1 FROM cc_tp_pairs p
      WHERE INSTR(',' || REPLACE(ModifierArguments.Value, ' ', '') || ',', ',' || p.ModifierId || ',') > 0
        AND INSTR(ModifierArguments.Value, p.Ids) = 0);
