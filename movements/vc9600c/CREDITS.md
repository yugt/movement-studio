# Sources and estimates

The sample geometry is illustrative. Dimensions are in millimetres.

List technical references, measurements, inferred dimensions, and the source and redistribution terms of any media used here.

## Star data

`src/prints/stars.json` (412 stars to magnitude 4 and 124 constellation line strings, both north of declination
-45°, J2000 degrees) is cut from `stars.6.json` and `constellations.lines.json` of the npm package
[d3-celestial](https://github.com/ofrohn/d3-celestial) 0.7.35 by `tests/reference.py`. Its readme names XHIP
(Anderson and Francis 2012, VizieR V/137D) as the star catalogue. The maker's own star selection and figures differ.

d3-celestial is under the BSD 3-Clause licence, reproduced as it requires:

> Copyright (c) 2015, Olaf Frohn. All rights reserved.
>
> Redistribution and use in source and binary forms, with or without modification, are permitted provided that the
> following conditions are met: 1. Redistributions of source code must retain the above copyright notice, this list
> of conditions and the following disclaimer. 2. Redistributions in binary form must reproduce the above copyright
> notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided
> with the distribution. 3. Neither the name of the copyright holder nor the names of its contributors may be used
> to endorse or promote products derived from this software without specific prior written permission.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED
> WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
> PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT,
> INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
> SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
> THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING
> IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

## Exterior

Measurements are in `measurements/` (numbers only), their meaning in `docs/EXTERIOR.md`. The pictures are renders by the
maker, reproduced by the press, copyright of their owners; none is stored or redistributed here.

- `aBlogtoWatch WW25-4, -7`: front and back, the main sources.
  https://www.ablogtowatch.com/ (Vacheron Constantin Les Cabinotiers Solaria Ultra Grand Complication, March 2025)
- `Swisswatches movement-2`: three-quarter back view, for heights. https://swisswatches-magazine.com/
- `SJX` front and back (same renders, smaller), used to look, not to measure. https://watchesbysjx.com/

Case 45 x 14.99 mm and the 5 mm Earth are the maker's figures as published by those sites. The roles of the flank
controls, the crystal edge and the moon's arbor are inferred.

## Movement

Press pictures and articles, used for measurement only. They belong to their owners and are not in this repository.

1. SJX, https://watchesbysjx.com/2025/04/vacheron-constantin-les-cabinotiers-solaria-ultra-grand-complication.html
2. SJX, https://watchesbysjx.com/2025/06/vacheron-constantin-solaria-interview-selmoni-bouquin.html
3. Monochrome, https://monochrome-watches.com/vacheron-constantin-solaria-ultra-grand-complication-world-most-complicated-wristwatch-41-complications-270th-anniversary-introducing/
4. aBlogtoWatch, https://www.ablogtowatch.com/new-release-vacheron-constantin-les-cabinotiers-solaria-ultra-grand-complication-la-premiere/
5. Swisswatches, https://swisswatches-magazine.com/vacheron-constantin-les-cabinotiers-solaria-ultra-grande-complication/

| Picture | Published by | Used for |
|---|---|---|
| `Vacheron-Constantin-LEs-Cabinotiers-Solaria-Ultra-Grand-Complication-WW25-14.jpg` | aBlogtoWatch | base movement, tourbillon parts |
| the same series, `-WW25-11.jpg` | aBlogtoWatch | second angle, tourbillon cage |
| `Vacheron-Constantin-Les-Cabinotiers-Solaria-back.jpg` | SJX | straight-on back, scale |
| `...-solaria-ultra-grand-complication-ref-9600c-000g-231c-movement-components.webp` | Swisswatches | astronomical module |

Measured numbers are in `measurements/movement.json`; heights, trains and functions marked inferred in
`docs/MOVEMENT.md` are estimates of this study.

## Patents

Read on patents.google.com; summarised in our words in `docs/PATENTS.md`, no figures or text copied. Inventor
Jean-Marie Bouquin, applicant Richemont International SA unless noted. Links: `https://patents.google.com/patent/<number>`.
Their use in calibre 3655 is our inference.

- Repeater: CH719609, CH719664, CH719883, CH719884 (EP4307054), CH719885, CH720109, CH720110
- Split seconds: CH720106
- Astronomy and module: CH719613, CH719732, CH710770, CH715167, CH713349
- Time zone, power reserve, stem: EP4361738 (CH720155), CH721098, CH720984
- Other inventors at Richemont, as technique only: CH714670 (year display, Vuillemez), EP3739395 (tides, Donzé)
