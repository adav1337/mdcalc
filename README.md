# mdcalc

Калькулятор для Linux в стиле Material 3 Expressive. Написан на Qt Quick.

![mdcalc](docs/screenshot.png)

- Кнопки меняют форму при нажатии.
- Ответ виден ещё до «=».
- Корень, степень, факториал, π и e открываются кнопкой ƒx.
- Цвета берутся из темы [caelestia](https://github.com/caelestia-dots/shell), если она установлена.
- Управляется с клавиатуры: Enter, Backspace, Esc, Ctrl+C / Ctrl+V.

## Установка

Нужны Qt 6.7+ и CMake.

```sh
git clone https://github.com/adav1337/mdcalc.git
cd mdcalc
./install.sh
```

Программа ставится в `~/.local` и появляется в меню. В KDE она открывается клавишей калькулятора. Удалить: `./uninstall.sh`.

Свою цветовую схему M3 можно передать через переменную `MDCALC_SCHEME` (JSON в формате caelestia).

## English

A Material 3 Expressive calculator for Linux, built with Qt Quick. Requires Qt 6.7+ and CMake. Install with `./install.sh`.

## Лицензия

Код распространяется по лицензии MIT. Шрифт Google Sans Flex — по SIL OFL 1.1 (`fonts/OFL.txt`).
