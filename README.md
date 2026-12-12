# Free Lag Check

A free tool for you and your friends that answers one question:
**is my game faster with the free Cloudflare WARP app turned on, or off?**

## [>> Click here to download it (ZIP) <<](https://github.com/jerryjxplays-create/free-lag-check/archive/refs/heads/main.zip)

## Why not a real ExitLag copy?

ExitLag pays for hundreds of servers around the world and sends your game through
whichever one is fastest for you. Those servers cost money, so a free copy can't exist.

Cloudflare WARP is the closest free thing: it sends your internet through Cloudflare's
worldwide network. Sometimes that lowers your ping, sometimes it raises it.
This tool tests both ways and tells you which one to use.

## How to use it (Windows 10 or 11)

1. Install **Cloudflare WARP** (free): go to https://one.one.one.one, download it for Windows,
   open it and make sure it's set to **WARP** (not just "1.1.1.1").
2. Download the ZIP with the **Click here to download it** link at the top of this page.
3. Right-click the ZIP, choose **Extract All**, then **Extract**.
4. In the extracted folder, double-click **Check Lag.bat**.
   If Windows says "Windows protected your PC", click **More info**, then **Run anyway**.
   (You can open `lag-check.ps1` in Notepad to see everything it does.)
5. Wait about 30 seconds. When it asks, turn WARP on (or off) in the WARP app, then press Enter.
6. Read the green line at the bottom. It tells you whether to play with WARP on or off.
   If a yellow line tells you to switch WARP, do that before you play.

Internet routes change, so it's worth running again now and then.

## What the numbers mean

It tests your connection to 16 Amazon (AWS) server regions, where many online games host
their servers. Each region is tested 6 times.

- **Ping**: how long a message takes to get there and back, in milliseconds. Lower is better.
- **Jitter**: how much the ping jumps around. Lower means smoother games.
- **Loss**: messages that never came back. Should be 0%.

Some games run their own server networks (Roblox and CS2, for example), so your in-game ping
can be a little different. The final test is always: play once with WARP on and once with it
off, and compare the ping the game shows.

## Good to know

- Free WARP has no data limit. You don't need to pay for WARP+.
- WARP is a VPN. With it on, some games (Roblox, for example) can put you on far-away servers,
  like Japan or Europe. If that happens, turn WARP off and rejoin the game.
- A few games don't like VPNs. If a game complains or won't connect with WARP on, turn it off.
- WARP can't fix Wi-Fi trouble inside your house. If jitter or loss is high even for your
  closest region, try a network cable or sit closer to the router.
