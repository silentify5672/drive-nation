# Drive Nation

A Roblox driving game: get your licences, earn money with driving jobs, buy and tune cars, and explore a big open map with AI traffic.

**Play it:** https://www.roblox.com/games/117881287000571

This repo holds the game's code (the Luau scripts). The map, cars and buildings live in the Roblox place itself.

## What's in the game

- **Driving.** All the car physics are written for the game: gears (automatic or manual), engine sounds by engine type, kerb help, seat fitting so big avatars fit small cars, and first-person view. On phones there are on-screen buttons.
- **Licence tests C1–C4.** Tests are timed and marked against the road rules: speed limits, red lights, give-way lines, signalling, parking bays. Each one ends with a marked result sheet.
- **AI traffic and pedestrians.**
  - Cars follow a lane map of the whole world (about 38,000 lane points), built by a tool from the road pieces.
  - They give way, queue at traffic lights, merge onto the highway, park in bays, and get themselves unstuck.
  - People walk the pavements and use zebra and light crossings.
- **Jobs.**
  - With a car: deliveries, taxi fares, courier runs and roadside rescue.
  - Forest jobs from the Ranger Station Post: supply runs to the campsite, Lakeside Village, the logging camp, the mine and Highland Camp, plus pick-up jobs (crafts to town, ore samples to the Rustvale scrapyard). The far villages pay the most.
  - Raceway jobs from the paddock: pit parts runs through the garages, a marshal flag run round the lap, tyre, spares and catering pick-ups.
  - On foot: litter picking and leaflet rounds.
  - Pay depends on the real road distance.
  - A job board shows about 70 job types, locked by licence.
- **Economy.**
  - Money comes from jobs, driving (paid per km, with a long-drive bonus), parking challenges and time trials.
  - The dealership has 54+ cars. You pay at a cashier, and you can take one free test drive a day.
- **Tuning garage.** Engine, turbo, tyre and brake upgrades (with a top-speed limit for each class), paint, rims, car-shaped underglow, spoilers, tint and number plates.
- **Season Pass.** 50 tiers with a free track and a paid track, titles, plate styles, and a car at the last tier.
- **Rustvale stunt district.**
  - A mega ramp, gap and rooftop jumps, and hidden stunt jumps to find.
  - Shared air physics: the faster you take off, the longer you float, and cars land on their wheels.
  - A biggest-jump leaderboard.
- **Timberline Forest.** A huge forest park reached by a bridge over the highway.
  - Lakes, rivers, about 23,000 trees, paved and dirt roads, and 7 trails.
  - Villages and landmarks: a ranger station, a ruined village with a church, a lakeside cabin village, a logging camp with a timber railway, an old mine and flooded quarry, a canyon with a waterfall and a cave behind it, a mud bog, an old mill and lookout towers.
  - 15 hidden spots to find, detail scenes and still wildlife.
  - The forest has its own GPS road network, joined to the town GPS.
- **Drive Nation Raceway.** A 6,700-stud circuit with kerbs, gravel traps, a pit lane, 16 drive-through garages, grandstands, Race Control, and a paddock with team trucks. The infield has a drift pad, a drag strip and a karting track. Circuit Road links it to Rustvale. That end of the road has a lane of food shops, a petrol station and a tyre garage.
- **Progression.** XP and levels, 74 badges, daily rewards with a 7-day streak, daily and weekly challenges, leaderboards, playtime gifts and redeem codes.
- **New-player flow.** A calm first minute: pick a free car, get a guided first delivery, and see the rest of the HUD bit by bit.
- **Performance mode.** For weak phones, it hides small details far away and lowers effects. It switches on by itself if the frame rate is low.

## Code layout

```
src/
  ServerScriptService/   server scripts (game rules, data, traffic, jobs, tests, shop, badges...)
  StarterPlayer/         client scripts (car controller, HUD, minimap, big map, UI)
  StarterGui/            UI scripts
  ReplicatedFirst/       loading screen
  ReplicatedStorage/     shared modules (car system, catalogue, tuning, season pass, stunt physics...)
  ServerStorage/         server-only modules (progression, addresses, car shape scanner...)
tools/                   Studio build and check tools used to make the world
```

`*.server.lua` = Script, `*.client.lua` = LocalScript, `*.lua` = ModuleScript. A folder with an `init.*` file is a script that has child scripts. The names follow [Rojo](https://rojo.space)'s conventions.

`tools/` holds the in-Studio builders and checkers used to make the world. They aren't run by the game itself. They include:
- road and highway builders, terrain and mountain roads
- the forest generator (land, water, roads, trees), the forest landmarks and the raceway builders
- house and district kits
- the lane-map builder
- map checks, a flicker (z-fighting) fixer, a ramp test rig, a tuning dyno, and more

**Not included:**
- the generated lane-map data (about 1.2 MB of numbers, rebuilt by `tools/RoadGraphBuilder`)
- the generated forest road data (`Traffic.ForestRoads` Data / Edges / Extra, made by `tools/ForestGen` and the raceway tools)
- old backups
- the redeem codes list

## How it was made

Designed, directed and tested by me (silentify5672), with Anthropic's Claude as the main coding and building tool through Roblox Studio. I decided what the game should be, planned the features, play-tested and checked everything, and ran it as a live game. Claude wrote most of the code and built most of the world from those plans.
