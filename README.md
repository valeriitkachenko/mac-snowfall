# mac-snowfall

Snowfall is a menu bar app that makes it snow on your Mac. Snow settles on top of your
windows, and now and then a small animal comes by to sweep it off.

![A window with fairy lights around it and a cat sweeping snow off the top](docs/window-with-fairy-lights.png)

- Snow builds up on windows and along the bottom of the screen.
- It moves with a window you drag, and falls off one you minimise.
- Fairy lights twinkle around your windows. You pick the style, size, twinkle and sides.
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

Click the snowflake in the menu bar to change the snow and lights, pick an animal, clear the
snow or quit.

<p>
  <img src="docs/settings-snow.png" width="32%" alt="Snow settings: style, flake size, amount and wind">
  <img src="docs/settings-lights.png" width="32%" alt="Lights settings: style, bulb size, twinkle and sides">
  <img src="docs/settings-helper.png" width="32%" alt="Helper settings: raccoon, cat, bear or deer">
</p>

## Find your way around the code

Everything is in `Sources`. `AppDelegate.swift` ties the parts together.

| Part | Files |
| --- | --- |
| Falling snow | `Snowfall`, `SnowDepth`, `FlakeArt` |
| Snow that settles | `Pile`, `PileCanvas` |
| Snow on windows | `WindowSnow`, `WindowDrift`, `CrumblingSnow` |
| Following windows | `WindowTracker`, `WindowMotion`, `DesktopWindow` |
| Drawing over the screen | `OverlayWindow`, `SnowHost` |
| Fairy lights | `WindowLights`, `FairyLights`, `FairyLightArt`, `WindowBorder` |
| Animals | `Sweeper`, `AnimalArt`, `AnimalPainter`, `AnimalPalette` |
| Settings and panel | `Settings`, `SnowOptions`, `LightOptions`, `Panel`, `PanelControls`, `PictureTile`, `SnowPreview` |
