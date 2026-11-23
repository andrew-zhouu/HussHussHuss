---
area: world
status: implemented
updated: 2026-11-23
sources:
  - ServerScriptService/Server/WorldBuilder.luau
  - ServerScriptService/Server/Downtown.luau
---
# Main Street and Buzzer Boulevard

> [!success] Implemented

The streets that connect everything. They exist so the town feels like one place and so the walk between training and performing has something to look at.

![[08-main-street-east.jpg]]

## Main Street, by the court

Built by `buildGround` in `WorldBuilder.luau`: the road, both sidewalks, a crosswalk between the court and the party's gate, street lamps, and cars parked along the party side, because everyone drove to the party.

## Main Street, heading east

Built by [ServerScriptService/Server/Downtown.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Downtown.luau).

- **South side shops:** 24H MART, ANKLE BREAKERS (a sneaker shop that is closed), FULL COURT PIZZA and BUZZER BEATER ARCADE.
- **North side:** THE BENCH diner with a mural, a hoarding with posters, and a bus stop.
- **Street life:** lamps, trees, benches, bins, a newspaper box, and a few people walking towards the club.

The signs carry the town's sense of humour (the mart sells "spare lungs"; the arcade's high score is "not yours"). New signage should keep that voice.

## Buzzer Boulevard

The avenue Main Street runs into. The club's forecourt is on the far side.

- Crossings, traffic signals, steam from a manhole, street-name signs.
- **Roadworks to the north and south:** fences, barriers, "ROAD CLOSED", a board announcing a new venue under construction, and a digger. These close the playable area and mark where future venues go.

## Wayfinding

Everything here exists to lead a new player from the party to the club without a map:

- A **billboard** for OVERTIME on the mart's roof, visible from the court.
- A **fingerpost** at the party's gate.
- **Chevrons in the pavement** that light up in sequence towards the club.
- **Banners** on the lamps.
- The club itself as the view at the end of the street.

## Intent to protect

The street is a **connector**, not a destination. It should stay readable at walking speed and keep pulling the eye east.

> [!todo] Planned
> Part of priority 5 in [[Development Priorities]]. Nothing is designed.
