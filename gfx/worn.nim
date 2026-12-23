## What heroes wear: a look and a shape for each item. The rig places the
## parts.
##
## Draw one figure per place an item is worn at, with `bones` holding each
## part's matrix from the shape to the world, and `wornNumbers`. Where an
## item is mirrored, use the shape that was opened `turned` and bones
## that mirror x themselves.

import std/[paths, strutils]
import kit/types
import ../core/kinds
import looks, renderer, shapes

type
  WornShape* = object
    straight*, mirrored*: ShapeId
    bones*: seq[ShapeBone]     ## at least one

const
  MoonbootsInks: array[3, Pair] = [
    [0xFFFAF0'u32, 0xB8B0E0'u32],
    [0xFFD75E'u32, 0xECB04C'u32],
    [0x8F8AA8'u32, 0x514C78'u32]]
  SkatesInks: array[8, Pair] = [
    [0xC6CFE2'u32, 0x59639A'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xFFC83A'u32, 0xC47C34'u32],
    [0x5B3788'u32, 0x2C1850'u32],
    [0xFF8A1C'u32, 0xFF8A1C'u32],
    [0xFFF0A0'u32, 0xFFF0A0'u32],
    [0x4A3A62'u32, 0x261A40'u32],
    [0xFFF4DC'u32, 0xB3A2D0'u32]]
  GloveInks: array[3, Pair] = [
    [0xFFFDF6'u32, 0xB0A8DC'u32],
    [0xFFEEC2'u32, 0xB08CC0'u32],
    [0xFFD257'u32, 0xB96E44'u32]]
  SoupInks: array[6, Pair] = [
    [0xF7ECD4'u32, 0xA492C6'u32],
    [0x5E3A72'u32, 0x331D4C'u32],
    [0xFFAB2E'u32, 0xE9953A'u32],
    [0xB0743E'u32, 0x5E2E42'u32],
    [0xFFFFFF'u32, 0xCFC4EC'u32],
    [0xFFD873'u32, 0xF2BF62'u32]]
  CardboardInks: array[5, Pair] = [
    [0xD8A468'u32, 0x7C4C58'u32],
    [0x50283A'u32, 0x2A1428'u32],
    [0xB98248'u32, 0x643848'u32],
    [0xF3DCAE'u32, 0xB48A8E'u32],
    [0x1C1230'u32, 0x0D0719'u32]]
  BackfireInks: array[6, Pair] = [
    [0xD2D8E6'u32, 0x5C6694'u32],
    [0xC9A27C'u32, 0x5A4A88'u32],
    [0x5C5878'u32, 0x2B2950'u32],
    [0x8F4E30'u32, 0x4A1F38'u32],
    [0x1C1428'u32, 0x0E0A18'u32],
    [0xFFB23C'u32, 0xD8582C'u32]]
  SuperballInks: array[4, Pair] = [
    [0xDCEA4E'u32, 0x9FB443'u32],
    [0xB457D2'u32, 0x7638A6'u32],
    [0xFFF0D0'u32, 0xB79FC6'u32],
    [0xF0B832'u32, 0x9A4F2E'u32]]
  HottrailInks: array[5, Pair] = [
    [0xE8BF80'u32, 0x97606A'u32],
    [0x5A2A3C'u32, 0x2A1430'u32],
    [0x8F4E30'u32, 0x4A1F38'u32],
    [0xFF9D2A'u32, 0xFF9D2A'u32],
    [0xFFF0A8'u32, 0xFFF0A8'u32]]
  PianoInks: array[6, Pair] = [
    [0x46345F'u32, 0x2C2048'u32],
    [0xFFF3DA'u32, 0xC4B0D8'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xD9B673'u32, 0x7C5060'u32],
    [0xA86F42'u32, 0x5A2A42'u32],
    [0x2C2040'u32, 0x180F28'u32]]
  DoubletapInks: array[5, Pair] = [
    [0xF2BF3C'u32, 0xB27A48'u32],
    [0xF6E6C4'u32, 0xA98CC4'u32],
    [0xC6CFE2'u32, 0x59639A'u32],
    [0xA06A3C'u32, 0x5A2A42'u32],
    [0xF0B832'u32, 0x9A4F2E'u32]]
  EvictionInks: array[6, Pair] = [
    [0xF3DFB0'u32, 0xC3A294'u32],
    [0xCFB383'u32, 0x8C6A78'u32],
    [0xB98A58'u32, 0x64384E'u32],
    [0xA06A3C'u32, 0x5A2A42'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0x5B3350'u32, 0x34193A'u32]]
  StrawInks: array[3, Pair] = [
    [0xFFF4E0'u32, 0xB7A0CC'u32],
    [0x3A2038'u32, 0x1C1026'u32],
    [0x9C1F3C'u32, 0x521038'u32]]
  UmbrellaInks: array[6, Pair] = [
    [0xF7CB3C'u32, 0xC4782C'u32],
    [0xF6E8C8'u32, 0xA88CC4'u32],
    [0xC6CFE2'u32, 0x59639A'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xFFF2D2'u32, 0xC09A8E'u32],
    [0x54406E'u32, 0x27193F'u32]]
  ParachuteInks: array[8, Pair] = [
    [0xB9AB68'u32, 0x65556A'u32],
    [0xF6E8C8'u32, 0xA88CC4'u32],
    [0x8C62AC'u32, 0x4C2F80'u32],
    [0xB26A3A'u32, 0x5C2A40'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0xF2B838'u32, 0xA8562E'u32],
    [0x74AC86'u32, 0x2F6066'u32]]
  SenderInks: array[6, Pair] = [
    [0xB26A3A'u32, 0x5C2A40'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0x8A3F84'u32, 0x4C1F5C'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0x9D86D4'u32, 0x5D4A9C'u32]]
  CactusInks: array[4, Pair] = [
    [0x62B04E'u32, 0x1C5C52'u32],
    [0xFFF0CC'u32, 0xC2A2BE'u32],
    [0xF58BE0'u32, 0xA43C9E'u32],
    [0xF2B838'u32, 0xA8562E'u32]]
  LeadbootsInks: array[6, Pair] = [
    [0xB2BBD4'u32, 0x565F94'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0x737D9E'u32, 0x33376A'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xF6E8C8'u32, 0xA88CC4'u32],
    [0xF0B48A'u32, 0xA8606A'u32]]
  BiglunchInks: array[7, Pair] = [
    [0xECA650'u32, 0xC27A42'u32],
    [0x7C4230'u32, 0x3E1B34'u32],
    [0xA6CF4C'u32, 0x3F7C4C'u32],
    [0xFFCF42'u32, 0xC67030'u32],
    [0xFFF0CC'u32, 0xC2A2BE'u32],
    [0xC6CFE2'u32, 0x59639A'u32],
    [0xB26A3A'u32, 0x5C2A40'u32]]

func look(pairs: openArray[Pair]; shader: string; mover = "worn"): Look =
  Look(inks: tones(pairs), shader: shader, mover: mover, lift: 1,
    pen: Pen(width: 0.9))

proc lookOf*(w: ItemKind): Look =
  ## What to give `openLook`. An item is drawn with its hero, outlined.
  case w
  of Moonboots: look(MoonbootsInks, "worn_moonboots")
  of Skates: look(SkatesInks, "worn_skates")
  of Glove: look(GloveInks, "worn_glove")
  of Soup: look(SoupInks, "worn_soup")
  of Cardboard: look(CardboardInks, "worn_cardboard")
  of Backfire: look(BackfireInks, "worn_backfire")
  of Superball: look(SuperballInks, "worn_superball")
  of HotTrail: look(HottrailInks, "worn_hottrail", "worn_hottrail")
  of Piano: look(PianoInks, "worn_piano")
  of DoubleTap: look(DoubletapInks, "worn_doubletap", "worn_doubletap")
  of Eviction: look(EvictionInks, "worn_eviction")
  of Straw: look(StrawInks, "worn_straw")
  of Umbrella: look(UmbrellaInks, "")
  of Parachute: look(ParachuteInks, "worn_parachute", "worn_parachute")
  of Sender: look(SenderInks, "worn_sender")
  of Cactus: look(CactusInks, "worn_cactus", "worn_cactus")
  of LeadBoots: look(LeadbootsInks, "worn_leadboots", "worn_leadboots")
  of BigLunch: look(BiglunchInks, "worn_biglunch")

proc openWorn*(r: var Renderer; w: ItemKind; art: Path): WornShape {.raises.} =
  ## Reads the item's model from `art`/models and `art`/cuts.
  let name = "items_" & toLowerAscii($w) & ".shape"
  let s = rigid(readShape(art / path("models/" & name & ".glb"),
    art / path("cuts/" & name & ".cut")))
  result = WornShape(straight: r.openShape(s), mirrored: r.openShape(turned(s)),
    bones: s.bones)

func wornNumbers*(live = Vec4(x: 0, y: 0, z: 0, w: 0);
    fit = Vec4(x: 1, y: 1, z: 1, w: 0); floor: float32 = -99):
    array[3, Vec4] =
  ## `live` is what the item shows, by item; `fit`
  ## stretches it around a body (`uFit`), and no part goes below `floor`.
  [live, fit, Vec4(x: floor, y: 0, z: 0, w: 0)]
