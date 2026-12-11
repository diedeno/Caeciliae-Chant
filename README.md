[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0.en.html)

# Caeciliae chant input

A [MuseScore 4](https://musescore.org) plugin for entering **Gregorian chant in square notation** with the Caeciliae font, and for importing chant from **gabc** files.

![icon](screenshot-caeciliae.png)

You type short neume codes and the words below them (or import a `.gabc` file). The plugin builds the score: one hidden note per syllable, with the neume as the first lyric line and the word syllable as the second. MuseScore does the spacing, the system breaks and the page layout, so the result is an ordinary MuseScore score that you can print, export and edit.

## Features

- Input window with a **live preview**, a **palette** of neumes with a mini staff to pick heights, and clickable syllables (click in the preview to select the code).
- Neumes: punctum, virga, inclinatum, quilisma, strophicus, oriscus, podatus, clivis, porrectus, torculus, liquescents, climacus, mora, episema, ictus, flat and natural, bars, V/R/A signs, custos.
- **Lines**: a custos or `#` ends a line (one measure per line, system break, clef repeated, custos at the end).
- **gabc import** (for example from [GregoBase](https://gregobase.selapa.net)): pitches, clefs, bars, accidentals, words with hyphens and the title. Notes are grouped into glyphs with the same rules as [Gregorio](https://github.com/gregorio-project/gregorio). Lines are broken by a measured *line length* (or at z marks / bars), and **Re-flow lines** does the same for typed chants.
- **Singing score**: exports the melody with the words as a MusicXML file, to sing or play in MuseScore, or to use with a singing synthesizer (for example OpenUtau). It is a separate file and does not change the engraving.
- Save and load the text (codes, words, title, melody), offsets for neumes and words, settings that are remembered.
- Follows the MuseScore light or dark theme.

## Requirements

- MuseScore 4 (the plugin uses the QML plugin API).
- The Caeciliae fonts, *Caeciliae* and *Caeciliae Staffless* (SIL Open Font License), installed on your system. (http://www.marello.org/projects/caeciliae)
- A score with a four-line staff and no visible clef, key signature, time signature or barlines. Use the supplied template `Caeciliae-template.mscz`.

## Installation

1. Install the Caeciliae fonts and restart MuseScore.
2. Unzip caeciliae-chant.zip to your MuseScore plugin folder (by default `Documents/MuseScore4/Plugins`).
3. Restart MuseScore, open *Plugins > Manage plugins* and enable **Caeciliae chant input**.
4. Open `Caeciliae-template.mscz` (save it under a new name), then start the plugin from *Plugins > Composing/arranging tools*.

## Quick start

1. In **Neume codes** type `7d\1p\2p\45P\54C`.
2. In **Words** type `Ky-\ri-\e\e-\lé-`.
3. Press **Insert into score**.

A backslash separates syllables in both lines; a word syllable that ends in `-` continues the word. Heights run from the bottom of the staff: `1 3 5 7` are the four lines, `2 4 6` the spaces, `0 A B` below the staff, `8 9 Z` above. The full code table and the other features are described in the manual (`Caeciliae_chant_input_manual.odt`).

To import a chant, press **Import gabc…** and choose a `.gabc` file. Tune *Line length %* in the Settings if the lines are too long or too short.

A Caeciliae Tutorial.pdf file is included in the Caeciliae-0.9.9.zip archive.

Reference sheets for this font are available at: https://forum.musicasacra.com/forum/discussion/3001/caeciliae-v0.9.9-is-out...

Read the Getting started manual https://github.com/diedeno/Caeciliae-Chant/blob/main/Caeciliae_chant_input_manual-v062.pdf

## Limitations

- The exact position of the custos at the end of a line and the final barline depend on the page settings; correct them by hand if needed.
- Complex gabc neumes are built from basic shapes and may need correcting in the code line.
- The singing score reads typed codes approximately for very unusual neume combinations.
- The plugin was developed with the help of Claude (Anthropic) and tested in MuseScore 4 by the author; bug reports with the exact syllable and a screenshot of the print are welcome.

## Licence

Copyright (c) 2026 Diego Denolf (graffesmusic).

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version. See [https://www.gnu.org/licenses/](https://www.gnu.org/licenses/).

The Caeciliae fonts are licensed under the SIL Open Font License, Version 1.1. Copyright (c) 2008-2010, Oblates of St. Joseph (http://www.marello.org/projects/caeciliae),
with Reserved Font Name Caeciliae.

Gregorio and gabc file format by The Gregorio project, with GLPv3 license.

gabc files and the scores you make from them have the licence of their source.
