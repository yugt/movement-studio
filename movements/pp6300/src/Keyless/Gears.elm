module Keyless.Gears exposing (face, outline, pinion, spur)

{-| The keyless work's wheels: spur wheels of any module, and the two halves of
its right-angle meshes, a pinion on the stem and face teeth on a wheel.
-}

import Cad.Solid exposing (Solid(..))
import Keyless.Plan as Plan
import Kit exposing (Point, polar, span)
import Layout exposing (Span)
import Watch.Cycloid as Cycloid


outline : { at : Point, teeth : Int, mate : Int, mod : Float, phase : Float } -> List Point
outline o =
    Cycloid.cadOutline (Cycloid.full o.teeth) (Cycloid.full o.mate) (o.mod * toFloat o.teeth / 2)
        |> List.map (Kit.rotate o.phase >> Kit.add o.at)


spur : { at : Point, teeth : Int, mate : Int, mod : Float, phase : Float, z : Span, bore : Float } -> Solid
spur o =
    Kit.prism o.z
        { outline = outline { at = o.at, teeth = o.teeth, mate = o.mate, mod = o.mod, phase = o.phase }
        , windows = []
        , holes =
            if o.bore > 0 then
                [ ( o.at, o.bore ) ]

            else
                []
        }


{-| Radial bars standing on a wheel's face, with a gap at the bearing where the
pinion meets them.
-}
face : { at : Point, contact : Float, from : Float, to : Float } -> Solid
face o =
    let
        pitch =
            2 * pi / toFloat Plan.faceTeeth

        bar i =
            let
                a =
                    o.contact + pitch * (toFloat i + 0.5)

                corner r w =
                    polar (polar o.at r a) w (a + pi / 2)
            in
            Kit.prism (span o.from o.to)
                { outline =
                    [ corner (Plan.facePitch - 0.2) -0.04
                    , corner (Plan.facePitch + 0.1) -0.045
                    , corner (Plan.facePitch + 0.1) 0.045
                    , corner (Plan.facePitch - 0.2) 0.04
                    ]
                , windows = []
                , holes = []
                }
    in
    Fuse (List.map bar (List.range 0 (Plan.faceTeeth - 1)))


{-| A pinion round the stem, from one `x` to another, a tooth pointing at the
calendar face.
-}
pinion : { from : Float, to : Float } -> Solid
pinion o =
    let
        pitch =
            2 * pi / toFloat Plan.pinionTeeth

        -- In a solid laid along x, (u, v) is (z less than the stem's, y).
        at r a =
            polar ( 0, Plan.stemY ) r a

        tooth i =
            let
                a =
                    pitch * toFloat i
            in
            [ at 0.72 (a - 0.13), at 1 (a - 0.06), at 1 (a + 0.06), at 0.72 (a + 0.13) ]
    in
    AlongX Plan.stemZ
        (Kit.prism (span o.from o.to)
            { outline = List.concatMap tooth (List.range 0 (Plan.pinionTeeth - 1))
            , windows = []
            , holes = []
            }
        )
