module Layout exposing (..)

{-| Numbers used by more than one module, in millimetres. Provisional until measured; see docs/DESIGN.md.
-}


type alias Axis =
    ( Float, Float )


caseRadius : Float
caseRadius =
    22.5


caseHeight : Float
caseHeight =
    14.99


movementRadius : Float
movementRadius =
    18


movementHeight : Float
movementHeight =
    10.96


{-| Back face of the astronomical module; its front is `movementHeight`.
-}
moduleBack : Float
moduleBack =
    8.16



-- Front subdials, as (x, y) from the civil dial


calendarAxis : Axis
calendarAxis =
    ( 0, 10.37 )


zoneAxis : Axis
zoneAxis =
    ( 8.78, 0 )


sunAxis : Axis
sunAxis =
    ( 0, -10.12 )


moonAxis : Axis
moonAxis =
    ( -8.86, 0 )



-- Depth bands, see docs/DESIGN.md


backCrystal : { from : Float, to : Float }
backCrystal =
    { from = -1.29, to = -0.69 }


backHands : { from : Float, to : Float }
backHands =
    { from = -0.65, to = -0.05 }


backDiscs : { from : Float, to : Float }
backDiscs =
    { from = 0, to = 1.05 }


base : { from : Float, to : Float }
base =
    { from = 1.1, to = 8.16 }


moduleDiscs : { from : Float, to : Float }
moduleDiscs =
    { from = 10.4, to = 10.93 }


dial : { from : Float, to : Float }
dial =
    { from = 10.96, to = 11.36 }


frontHands : { from : Float, to : Float }
frontHands =
    { from = 11.42, to = 12.5 }


frontCrystal : { from : Float, to : Float }
frontCrystal =
    { from = 12.55, to = 13.7 }



-- Minute counter of the chronograph, in front view


counterAxis : Axis
counterAxis =
    ( 0, 12.09 )



-- Base arbors: photo where noted in measurements/movement.json, else inferred


tourbillonAxis : Axis
tourbillonAxis =
    ( 0, -12.35 )


barrelAxis : Axis
barrelAxis =
    ( 11.3, 0 )


strikeBarrelAxis : Axis
strikeBarrelAxis =
    ( -11.84, 0 )


{-| The stem lies along x at y 0.
-}
stemZ : Float
stemZ =
    4.2


{-| The chronograph wheel's drive and the cage's: 100 teeth each, joined by two coupling wheels of 38.
The cage's stands at the very back of the cage, behind the cross arms, as in the photograph.
-}
chronoModule : Float
chronoModule =
    0.078


cageDriveZ : { from : Float, to : Float }
cageDriveZ =
    { from = 1.85, to = 2.1 }


{-| The pinion of 12 on the cage, meshing with the third wheel.
-}
cagePinionZ : { from : Float, to : Float }
cagePinionZ =
    { from = 4.3, to = 4.9 }


{-| Hour wheel of the module at the centre, two turns a day.
-}
hourDrive : { teeth : Int, module_ : Float, from : Float, to : Float }
hourDrive =
    { teeth = 60, module_ = 0.1, from = 9.1, to = 9.35 }


{-| Discs and rings of the back face turned by the base.
-}
backRings : { from : Float, to : Float }
backRings =
    { from = 0.7, to = 1.03 }
