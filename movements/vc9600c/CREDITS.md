# Sources and estimates

An independent study. Dimensions are in millimetres. What is measured, taken from a patent or inferred is marked part
by part (`docs/EVIDENCE.md`). No picture, article text or patent figure is stored or redistributed here: the pictures
are renders and photographs by the maker and the press and belong to their owners; they were used to measure and to
look at. The maker's own web site refuses automated access and was not used.

## Articles

| Source | Taken from it |
|---|---|
| [SJX, April 2025](https://watchesbysjx.com/2025/04/vacheron-constantin-les-cabinotiers-solaria-ultra-grand-complication.html) | published facts about the movement and module |
| [SJX, interview, June 2025](https://watchesbysjx.com/2025/06/vacheron-constantin-solaria-interview-selmoni-bouquin.html) | design of the movement, module and repeater |
| [Monochrome](https://monochrome-watches.com/vacheron-constantin-solaria-ultra-grand-complication-world-most-complicated-wristwatch-41-complications-270th-anniversary-introducing/) | the list of 41 complications, sizes, parts and jewel counts, case and dial description |
| [aBlogtoWatch](https://www.ablogtowatch.com/new-release-vacheron-constantin-les-cabinotiers-solaria-ultra-grand-complication-la-premiere/) | published facts |
| [Swisswatches](https://swisswatches-magazine.com/vacheron-constantin-les-cabinotiers-solaria-ultra-grande-complication/) | published facts |

## Pictures, as references only

Addresses are in `measurements/picks.json`; only pixel coordinates and measured numbers are in this repository.

| Picture | Published by | Used for |
|---|---|---|
| `WW25-4`, `WW25-7` (front, back) | aBlogtoWatch | exterior measurements (`measurements/exterior.json`) |
| `movement-2` (three-quarter back) | Swisswatches | heights of the case |
| `WW25-14`, `WW25-11` (base movement, removed tourbillon) | aBlogtoWatch | base movement and tourbillon (`measurements/movement.json`) |
| straight-on back | SJX | scale of the movement |
| movement components (astronomical module) | Swisswatches | module arbors, wheels and bridges |
| front and back renders | SJX and others | looking at colour and finish |

Case 45 x 14.99 mm, movement 36 x 10.96 mm and the 5 mm Earth are the maker's figures as the press gives them. The
roles of the flank controls, the crystal edge and the moon's arbor are inferred.

## Patents

Read on patents.google.com and summarised in our words in `docs/PATENTS.md`; no figures or text copied. Inventor
Jean-Marie Bouquin, applicant Richemont International SA unless noted; links are
`https://patents.google.com/patent/<number>`. Their use in calibre 3655 is our inference.

| Patents | Taken for |
|---|---|
| CH719609, CH719664, CH719883, CH719884 (EP4307054), CH719885, CH720109, CH720110 | the repeater (`docs/STRIKE.md`) |
| CH720106 | split-seconds pivoting and isolator |
| CH719613 | the grooved year wheel |
| CH719732, CH710770, CH715167, CH713349 | module, sky discs, object tracking, equation and tropical train |
| EP4361738 (CH720155), CH721098, CH720984 | second time zone, power reserve, stem |
| CH714670 (Vuillemez), EP3739395 (Donzé), other inventors at Richemont | year display and tides, as technique only |

## Astronomy

Sun and moon follow Jean Meeus, *Astronomical Algorithms*, chapters 25 and 49 (`docs/SKY.md`); the constellation of
the Sun follows the IAU boundaries. The coastlines on the Earth are drawn freehand.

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

## Fonts and sound

Print lettering uses [Jost](https://github.com/indestructible-type/Jost) and Noto Sans Display from the `@fontsource`
packages, both under the SIL Open Font License 1.1; the engraved script uses the viewer's own serif italic. The
repeater's sound is synthesized; no recording was used.
