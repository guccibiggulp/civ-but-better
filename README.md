# Even Better Game 0.2.1 • Local test build

For Civilization VI on Windows with Rise and Fall and Gathering Storm. This package includes unmodified Better Balanced Game 7.5.0 from https://github.com/CivilizationVIBetterBalancedGame/BetterBalancedGame with its MIT license. EBG is a separate dependent mod. Keep both versions the same on every machine.

Version 0.2.1 runs after BBG_LoadLast and fixes missing wonder references and the Norway start bias table when playing without Better Balanced Maps. Replace the older Even Better Game folder before starting Civ VI.

World Rankings → Economic Victory now displays per-civilization gold share, trade partners and dependency progress. The first report is generated at the start of a turn. EBG includes the BBG 7.5.0 rankings integration with the upstream MIT notice.

![Economic victory artwork](art/Port.png)

## Start here

1. Download the repository using **Code → Download ZIP** and extract it. Exit Civ VI and copy only the **Even Better Game** and **Better Balanced Game** folders into Documents\My Games\Sid Meier's Civilization VI\Mods. Each mod folder should directly contain its .modinfo file. Avoid a duplicate Workshop copy of BBG.
2. Open Additional Content → Mods. Enable both expansions, Better Balanced Game 7.5.0 and Even Better Game. For the first test use just those gameplay mods.
3. Create a fresh Gathering Storm game on EBG Continents. Try a four-player small map. Advance one turn and click the ship medallion on the left. Check the trade ledger. No need to play to the final era to see the art.
4. Before sending a trader, check that gold and resources are unavailable in ordinary diplomacy. Establish a route and try again. The first route should never award a victory. Test with a disposable save.
5. If anything is missing, preserve Lua.log, Modding.log and Database.log from %LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs before restarting. Search for [EBG]. Network tests also use net_connection_debug.log and net_message_debug.log. Keep these private.
6. Disable EBG before BBG to return to other games. Keep both mods for saves created with this setup.

## Prototype rules

### Economic victory

Each living major civilization counts, human or AI. City-states and eliminated players do not count. The same checks apply to everyone. Start a fresh game with identical mod versions.

- Reach the Industrial Era, meet every surviving major, and own at least three Banks and one Stock Exchange.
- Hold at least 40% of world gold reserves and earn at least 30% of gross gold per turn.
- Sustain at least 60% of rivals, rounded up. Each requires an active route in either direction. Two of three rivals qualify in a four-player game. Duplicate routes never inflate the partner count.
- Gold support must account for at least 20% of the recipient's gross income and turn a deficit into nonnegative net income. Recurring payments and the recipient's route earnings qualify.
- Strategic shipments must cover at least 25% of consumption during a domestic shortage. Bulk coverage is estimated using the larger of the shortfall or a quarter of demand. Instant trades may disappear before sampling. Where the gameplay API cannot read extraction, resource credit and extra extraction are skipped. Gold support remains available.
- After qualification, everyone gets an in-game warning. Lose any requirement and the dominance countdown resets. Interrupted partners restart their own streak. Hover over your Economic Victory row for details. Ties favor greater reserves, then lower player ID.

| Speed | Consecutive turns per partner | Further turns of dominance |
|---|---:|---:|
| Online | 5 | 10 |
| Quick | 7 | 13 |
| Standard | 10 | 20 |
| Epic | 15 | 30 |
| Marathon | 30 | 60 |

### Other rules
- For each yield the best connected teacher provides up to 30% of their yield multiplied by gap / (gap + 5), capped at 80% of their output minus your output, rounded down to whole points. Gap means technologies or civics. This directly advances current research or civics once per turn. Your normal output is never reduced. Each first effective student grants a permanent +1% Space Race production or +1% tourism. The ledger shows cumulative points.
- Standard diplomacy screens restrict gold and goods. AI-only deals, other UI mods, and existing agreements can bypass that restriction.
- Strategic extraction and storage use 1.25 raised to the number of eras after Ancient. Extra extraction carries fractions. Capacity scales at era transitions using the iron limit as a common baseline. Buildings added mid-era are accounted for at the next transition. Luxury and bonus resources retain their native non-stockpile behavior.
- EBG Continents relocates oil outside flat desert or jungle with at least two adjacent jungle tiles. Deposits without a valid replacement are dropped. Other generated maps use terrain rules only. Selected minerals, crops and animals have revised habitats. Other resources retain native/BBG habitats. Map mods and hand-placed resources may override these rules.
- Combat and support units gain 1% bonus per point of city production, capped at +100%. For example, 20 production adds 4, 50 adds 25 and 100 adds 100. Each global turn awards extra progress to the current build. Fractions carry over by unit type. The queue estimate may exclude this extra progress. Normal bonuses and BBG unit costs stay in place. Direct prerequisite technologies cost twice as much, including shared civilian unlocks. Civics are unchanged.

## Network test

The connected non-host can request a host snapshot from the ledger when that API is available. Limit one request per turn. Auto recovery starts off. When enabled it requests a snapshot if the same host disconnects and returns while the client stays in-session. It does not reconnect a fully disconnected client, repair packet loss, or prevent simulation desyncs. No external telemetry. Recovery is experimental. Save first.

## Verification scope

SQL was exercised on copies of the local debug databases with a stand-in for the engine hash function. Lua was run against synthetic game objects for economy, map, diplomacy and snapshot tests. The updated rankings and multiplayer recovery still need live verification. Linux compatibility is unverified.
