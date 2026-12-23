## The three bands and their pieces: tempo, loop, loudness and chords.

type
  Style* {.pure.} = enum
    ## The band the player picks.
    Brass = "brass", Ska = "ska", Breaks = "breaks"

  Part* {.pure.} = enum
    Title = "title", Day1 = "day1", Day2 = "day2", Night = "night",
    Final = "final", Win = "win", Lose = "lose"

  Piece = object
    bar*: float64               ## seconds per bar
    bars*: int
    loopStart*, loopEnd*: float64 ## in seconds; both 0: plays once
    loud*: float64              ## in LUFS
    chords*: string             ## spread evenly over the bars

const
  FirstBeat* = 0.012            ## seconds from a piece's start to its first bar
  Pieces*: array[Style, array[Part, Piece]] = [
    Brass: [
      # Showtime!
      Title: Piece(bar: 1.666667, bars: 48, loopStart: 13.345333, loopEnd: 80.012, loud: -13.98,
        chords: "F# Bbm Bbm Bm Bm Bbm Gm B F# Bbm Gm F# F# Ebm B Gm F# Ebm " &
          "B Em F# Bm Bm Bm"),
      # Town Square
      Day1: Piece(bar: 2.086957, bars: 48, loopStart: 33.403312, loopEnd: 100.185917, loud: -14.35,
        chords: "C Cm Ab Bbm Cm Bbm Bb Bbm Ab Eb Bbm Bbm C#m Cm C Cm Ab Bbm " &
          "Cm Bbm Bbm Bbm C# Eb"),
      # Tokyo Map
      Day2: Piece(bar: 1.804511, bars: 52, loopStart: 21.666146, loopEnd: 93.846583, loud: -13.95,
        chords: "Ebm Ebm Ebm Ebm Bbm Bbm Bbm Bbm Ebm Bbm Ebm Bbm Bbm Bbm " &
          "Bbm Bbm Ebm Gm Ebm Bbm Ebm Bbm Ebm Bbm Bbm Eb"),
      # Peace Fighter
      Night: Piece(bar: 1.655173, bars: 48, loopStart: 13.253375, loopEnd: 79.460292, loud: -13.06,
        chords: "Ab Ab Ab Ab Ebm Ebm C# Ebm Ebm Ebm C# Abm Cm Abm Ab Ab Ab " &
          "Ab Ab Ab Ab Ab Ab Ab"),
      # Lucid Drive
      Final: Piece(bar: 1.481482, bars: 48, loopStart: 11.863854, loopEnd: 71.123125, loud: -13.93,
        chords: "Am D Gm D Gm Am Dm Am D D D D F#m Dm Gm Dm Gm Dm Gm D Gm " &
          "Am Am Dm"),
      # Showtime!
      Win: Piece(bar: 1.666667, bars: 4, loud: -13.64, chords: "Bm"),
      # Town Square
      Lose: Piece(bar: 2.086957, bars: 3, loud: -14.81, chords: "Ebm")],
    Ska: [
      # Intro to CHIEN SNOWBOARD 96' Demo Edition
      Title: Piece(bar: 2.181819, bars: 16, loopStart: 0.012, loopEnd: 34.921104, loud: -15.38,
        chords: "C# C# F#m C# Abm C# Abm C#"),
      # Ska Snow Track
      Day1: Piece(bar: 2, bars: 16, loopStart: 0.012, loopEnd: 32.012, loud: -14.14, chords: "E"),
      # Rock'n Roll Circuit
      Day2: Piece(bar: 1.92, bars: 24, loopStart: 0.012, loopEnd: 46.092, loud: -14.01,
        chords: "E B B F# F# B B B B B B F#"),
      # Fight The Baddy
      Night: Piece(bar: 2.222222, bars: 36, loopStart: 0.012, loopEnd: 80.012, loud: -14,
        chords: "Em C Em C Em C Dm Am A C Em C Em C Dm Am A C"),
      # Saint Bernard Snow Track
      Final: Piece(bar: 1.509434, bars: 48, loopStart: 0.012, loopEnd: 72.464854, loud: -14.36,
        chords: "C#"),
      # You win at snowboard
      Win: Piece(bar: 1.6, bars: 8, loud: -14.47, chords: "Dm"),
      # You lose at snowboard
      Lose: Piece(bar: 2, bars: 8, loud: -15.58, chords: "F Eb F Cm")],
    Breaks: [
      # Jungle Jungle
      Title: Piece(bar: 1.5, bars: 40, loopStart: 12.012, loopEnd: 60.012, loud: -14.38,
        chords: "Fm Fm F# Fm F# F# Fm F# F# Bbm Fm F# F# Fm Fm C# F# F# Fm " &
          "Fm"),
      # Monica's Groove
      Day1: Piece(bar: 1.714286, bars: 40, loopStart: 0.012, loopEnd: 68.583438, loud: -14.54,
        chords: "C Bbm C Bbm C Bbm F Cm C F C Bbm C F C Bbm F F#m C Bbm"),
      # Ocean Base
      Day2: Piece(bar: 1.751825, bars: 44, loopStart: 7.019292, loopEnd: 77.092292, loud: -13.62,
        chords: "Dm Dm G Dm Dm Dm G Dm Dm Ebm Em C C C Em D G Dm Dm Dm G Dm"),
      # Moonlight Carnival
      Night: Piece(bar: 1.490683, bars: 40, loopStart: 0.012, loopEnd: 59.639333, loud: -13.63,
        chords: "Bm Bm D D Bm Bm D Dm Bb D D Em D Em D C#m Bb Em D Em"),
      # Snow On Mars
      Final: Piece(bar: 1.437126, bars: 56, loopStart: 11.509, loopEnd: 80.491062, loud: -13.87,
        chords: "Fm F#m Bbm Bbm C# C# D D D Fm F#m Fm Fm C# F#m F# Fm F#m " &
          "F#m Fm Fm C# F#m F# Fm F#m Bbm Bb"),
      # Monica's Groove
      Win: Piece(bar: 1.714286, bars: 4, loud: -14.81, chords: "C Fm"),
      # Ocean Base
      Lose: Piece(bar: 1.751825, bars: 3, loud: -14.03, chords: "Ebm")]]
