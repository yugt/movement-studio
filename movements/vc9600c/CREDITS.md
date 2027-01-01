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
