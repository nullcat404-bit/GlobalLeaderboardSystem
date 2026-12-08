# Global Leaderboard System

A global coins leaderboard for Roblox, shared across every server.

<!-- TODO: add a GIF or video here -->

## Features

- Top players saved in an `OrderedDataStore` and refreshed on a timer.
- Shows up to 50 rows, built from a reusable `LeaderboardRow` class.
- Player data saved with ProfileStore.
- A small coin spawner to test it: collect coins and watch your rank change.

## Structure

```
src/
  server/Services/   LeaderboardService, DataService, CoinSpawnerService
  client/            LeaderboardUIController, LeaderboardRow
  shared/            PlayerDataTemplate, NumberUtils
```

## Tech

- Luau with `--!strict` type checking
- [Knit](https://github.com/Sleitnick/Knit) services and controllers
- [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) for player data
- [Rojo](https://rojo.space) and [Wally](https://wally.run) for the project and packages

## Running it

You need [Rokit](https://github.com/rojo-rbx/rokit) to install the toolchain (Rojo and Wally).

```bash
rokit install
wally install
rojo build -o GlobalLeaderboardSystem.rbxl
rojo serve
```

Open `GlobalLeaderboardSystem.rbxl` in Roblox Studio and connect the Rojo plugin.
