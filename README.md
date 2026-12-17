# Even Better Game 0.1.3 • Local test build

For Civilization VI on Windows with Rise and Fall and Gathering Storm. This package includes unmodified Better Balanced Game 7.5.0 from https://github.com/CivilizationVIBetterBalancedGame/BetterBalancedGame with its MIT license. EBG is a separate dependent mod. Keep both versions the same on every machine.

Version 0.1.3 runs after BBG_LoadLast and fixes missing wonder references and the Norway start bias table when playing without Better Balanced Maps. Replace the older Even Better Game folder before starting Civ VI.

World Rankings → Economic Victory now displays per-civilization gold share, trade partners and dependency progress. The first report is generated at the start of a turn. EBG includes the BBG 7.5.0 rankings integration with the upstream MIT notice.

![Economic victory artwork](art/Port.png)

## Start here

1. Download the repository using **Code → Download ZIP** and extract it. Exit Civ VI and copy only the **Even Better Game** and **Better Balanced Game** folders into Documents\My Games\Sid Meier's Civilization VI\Mods. Each mod folder should directly contain its .modinfo file. Avoid a duplicate Workshop copy of BBG.
2. Open Additional Content → Mods. Enable both expansions, Better Balanced Game 7.5.0 and Even Better Game. For the first test use just those gameplay mods.
3. Create a fresh Gathering Storm game on EBG Continents. Try a four-player small map. Advance one turn and click the ship medallion on the left. Check the trade ledger. No need to play to the final era to see the art.
4. Before sending a trader, check that gold and resources are unavailable in ordinary diplomacy. Establish a route and try again. In a four-player game, two dependent partners and strictly over half of all living majors' gold should trigger victory. Test with a disposable save.
5. If anything is missing, preserve Lua.log, Modding.log and Database.log from %LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs before restarting. Search for [EBG]. Network tests also use net_connection_debug.log and net_message_debug.log. Keep these private.
6. Disable EBG before BBG to return to other games. Keep both mods for saves created with this setup.

## Prototype rules

- The ledger samples living major civilizations each global turn. Each partner counts once, with a live route either way. Required partners round up. A gold recipient must have nonnegative net income that would be negative without that partner's recurring payment or the recipient's outgoing route income. A lump sum of gold does not establish ongoing support.
- For strategic goods, current unit and power consumption must exceed scaled local extraction. Only shipments exposed by the game deal API can be attributed. Bulk coverage is estimated from quantity divided by shortage. Instant deals that disappear before sampling can be missed. This is not complete inventory provenance.
- The victory panel appears on qualification. The script requests the native win on the following global turn if the game has no winner. Native end screens, AI behavior and team games are unverified. Use free-for-all for the first test.
- For each yield the best connected teacher provides up to 30% of their yield multiplied by gap / (gap + 5), capped at 80% of their output minus your output, rounded down to whole points. Gap means technologies or civics. This directly advances current research or civics once per turn. Your normal output is never reduced. Each first effective student grants a permanent +1% Space Race production or +1% tourism. The ledger shows cumulative points.
- Standard diplomacy screens restrict gold and goods. AI-only deals, other UI mods, and existing agreements can bypass that restriction.
- Strategic extraction and storage use 1.25 raised to the number of eras after Ancient. Extra extraction carries fractions. Capacity scales at era transitions using the iron limit as a common baseline. Buildings added mid-era are accounted for at the next transition. Luxury and bonus resources retain their native non-stockpile behavior.
- EBG Continents relocates oil outside flat desert or jungle with at least two adjacent jungle tiles. Deposits without a valid replacement are dropped. Other generated maps use terrain rules only. Selected minerals, crops and animals have revised habitats. Other resources retain native/BBG habitats. Map mods and hand-placed resources may override these rules.
- Trainable combat and support units cost half production, rounded up, before existing bonuses. Purchase and upgrade costs derived from production may change too. Direct prerequisite technologies cost twice as much, including shared civilian unlocks. Civics are unchanged.

## Network test

The connected non-host can request a host snapshot from the ledger when that API is available. Limit one request per turn. Auto recovery starts off. When enabled it requests a snapshot if the same host disconnects and returns while the client stays in-session. It does not reconnect a fully disconnected client, repair packet loss, or prevent simulation desyncs. No external telemetry. Recovery is experimental. Save first.

## Verification scope

SQL was exercised on copies of the local debug databases with a stand-in for the engine hash function. Lua was run against synthetic game objects for economy, map, diplomacy and snapshot tests. The updated rankings and multiplayer recovery still need live verification. Linux compatibility is unverified.




