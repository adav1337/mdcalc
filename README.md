# mdcalc

A Material 3 Expressive calculator for Linux, built with Qt Quick.

![mdcalc](docs/screenshot.png)

- Keys change shape when pressed.
- The result shows up as you type.
- √, power, factorial, π and e sit behind the ƒx button.
- Colors come from the [caelestia](https://github.com/caelestia-dots/shell) or [illogical-impulse](https://github.com/end-4/dots-hyprland) (quickshell) theme when it is installed. If both are present, the most recently updated one wins.
- Works from the keyboard: Enter, Backspace, Esc, Ctrl+C / Ctrl+V.

## Install

Requires Qt 6.7+ and CMake.

```sh
git clone https://github.com/adav1337/mdcalc.git
cd mdcalc
./install.sh
```

It installs to `~/.local` and appears in the app menu. On KDE it opens with the calculator key. To remove it, run `./uninstall.sh`.

To use your own M3 color scheme, point `MDCALC_SCHEME` at a JSON file in the caelestia format or a flat illogical-impulse `colors.json`.

## На русском

Калькулятор для Linux в стиле Material 3 Expressive. Для сборки нужны Qt 6.7+ и CMake, установка: `./install.sh`.

## License

The code is MIT. The Google Sans Flex font is under SIL OFL 1.1 (`fonts/OFL.txt`).
