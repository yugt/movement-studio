module Mesh exposing (Frame, Msg, State, frame, initial, overlay, panel, picker, update)

import Gearing as G
import Html.Lazy exposing (lazy, lazy2)
import Studio.Meshing as Study
import Watch.Cycloid as Cycloid


type alias State =
    Study.State G.Pair { input : Cycloid.Dimensions, output : Cycloid.Dimensions, locking : Bool }


type alias Msg =
    Study.Msg G.Pair


study name left right pair =
    Study.Study name left right pair pair.input.n pair.output.n


studies =
    [ study "Barrel → centre" "Barrel" "Centre pinion" G.barrel
    , study "Centre → third" "Centre wheel" "Third pinion" G.centre
    , study "Third → fourth" "Third wheel" "Fourth pinion" G.third
    , escapeStudy
    , study "Cannon → minute" "Cannon pinion" "Minute wheel" (G.Pair G.cannon.output G.cannon.input)
    , study "Minute → hour" "Minute pinion" "Hour wheel" (G.Pair G.hour.output G.hour.input)
    , study "Minute → idler" "Minute wheel" "Intermediate wheel" G.idler
    , study "Idler → setting" "Intermediate wheel" "Setting wheel" G.setting
    , study "Crown → ratchet" "Crown wheel" "Ratchet" (G.Pair G.winding.output G.winding.input)
    ]


escapeStudy =
    study "Fourth → escape" "Fourth wheel" "Escape pinion" G.fourth


initial =
    Study.initial geometry escapeStudy


update =
    Study.update geometry


geometry pair =
    { input = Cycloid.dimensions pair.input.cut pair.output.cut
    , output = Cycloid.dimensions pair.output.cut pair.input.cut
    , locking = False
    }


overlay state =
    Study.overlay state state state.world


picker state =
    lazy gearPicker state.study


gearPicker =
    Study.picker studies


panel state =
    lazy2 gearPanel state.study state.world


gearPanel current profiles =
    let
        input =
            current.pair.input
    in
    Study.panel studies current profiles (2 * input.r / toFloat input.n) "Tooth form after ETA's 6497 drawings. Not factory dimensions."


type alias Gear =
    { x : Float, y : Float, r : Float, n : Int, id : String }


type alias Frame =
    { a : Gear, b : Gear, fit : Bool, cycles : Float, unit : Float, x : Float, y : Float, tilt : Float }


frame s =
    let
        gear g =
            Gear (Tuple.first g.center) (Tuple.second g.center) g.r g.n g.id

        size =
            Study.layout s s

        input =
            s.study.pair.input

        output =
            s.study.pair.output

        line =
            atan2 (Tuple.second output.center - Tuple.second input.center) (Tuple.first output.center - Tuple.first input.center)

        phase =
            (line - input.angle) * toFloat input.n / (2 * pi)
    in
    Frame (gear input) (gear output) s.fit (s.cycles + phase - toFloat (round phase) - (pi / 4 - 0.022) / pi) size.unit (size.x - s.width / 2) (s.height / 2 - size.y) size.tilt
