# mac-snowfall

Snowfall is a small menu bar app that makes it snow on your Mac. Snow falls over the
screen, settles on top of your windows, and now and then a little animal comes by to
sweep it off.

- Four snow styles, five flake sizes, and settings for amount and wind
- Snow builds up on window tops and along the bottom of the screen
- It follows windows as you drag them, and crumbles off when you minimise them
- Pick a raccoon, cat, bear or reindeer to do the sweeping
- Clicks pass straight through, and the snow stays behind the Dock and menu bar

It reads the position and size of your windows, never what is in them, and needs no
special permissions.

## Build and run

You need Apple's Command Line Tools (`xcode-select --install`). Xcode is not required.

```sh
./build.sh
open Snowfall.app
```

Click the snowflake in the menu bar for settings, or to quit.

Built and tested on macOS 27.2 with Apple silicon. The app needs macOS at least as new
as the one it was built on.

## Code

| File | What it does |
| --- | --- |
| `main.swift` | Starts the app and connects everything |
| `Snow.swift` | Falling flakes: styles, sizes, amount and wind |
| `Pile.swift` | How snow settles and builds up |
| `WindowSnow.swift` | Snow and animals on top of windows |
| `WindowTracker.swift` | Follows windows as they move, resize and minimise |
| `Sweeper.swift` | How an animal walks and sweeps |
| `AnimalArt.swift` | Draws the animals |
| `Panel.swift` | The menu bar panel |
| `Settings.swift` | Saved settings |
