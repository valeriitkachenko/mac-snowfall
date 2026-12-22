# mac-snowfall

Snowfall is a menu bar app that makes it snow on your Mac. Snow settles on top of your
windows, and now and then a small animal comes by to sweep it off.

![A raccoon sweeping snow off the top of a window](docs/raccoon-sweeping-snow.png)

- Snow builds up on windows and along the bottom of the screen.
- It moves with a window you drag, and falls off one you minimise.
- A raccoon, cat, bear or deer does the sweeping.
- You choose the flake style and size, the amount of snow and the wind.
- Clicks go straight through the snow, and it stays behind the Dock and menu bar.

Snowfall needs no special permissions. It reads where your windows are, never what is in
them.

## Install

You need Apple's Command Line Tools, but not Xcode:

```sh
xcode-select --install
```

Then build and open the app:

```sh
./build.sh
open Snowfall.app
```

Built and tested on macOS 27.2 with Apple silicon.

## Use

Click the snowflake in the menu bar to change the snow, pick an animal, clear the snow or
quit.

## Find your way around the code

Everything is in `Sources`. `AppDelegate.swift` ties the parts together.

| Part | Files |
| --- | --- |
| Falling snow | `Snowfall`, `SnowDepth`, `FlakeArt` |
| Snow that settles | `Pile`, `PileCanvas` |
| Snow on windows | `WindowSnow`, `WindowDrift`, `CrumblingSnow` |
| Following windows | `WindowTracker`, `WindowMotion`, `DesktopWindow` |
| Drawing over the screen | `OverlayWindow`, `SnowHost` |
| Animals | `Sweeper`, `AnimalArt`, `AnimalPainter`, `AnimalPalette` |
| Settings and panel | `Settings`, `SnowOptions`, `Panel`, `PanelControls`, `PictureTile`, `SnowPreview` |
