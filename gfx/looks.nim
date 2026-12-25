## The game's materials: each one's inks and shader settings.
## `shaders/looks/<name>.glsl` says which numbers each shader reads.

{.feature: "staticContracts".}

import std/colors
import renderer

type
  Material* {.pure.} = enum
    Digby, Halley, Khep, KhepBall, Laika, Sputnik, Mira, Moss, Newt, Nox, Thump, Moon, Tower,
    Core, Crab, WarmCrab, Floor, Stone,
    Coil,       ## the snail's house
    Snail, Gong, Petal, Leaves, Life, Stands, Works, Around, Crowd, Guest, Paper, Sails, Owl,
    Rubble, Lump, Bit, Mound, Acorn, Seed, Flower, Hedge, Bramble, Oak, Bird, Apple, Pebble,
    Crescent, Shard, BouncyBall, FallenPiano, FallenLid, Notice, KickBoot, OpenUmbrella, Canopy,
    RipCord, FlyingLetter, LetterSeal, FlyingSpine, GoldenPrint, PalmPrint, FlyingBowl, JetFlame,
    Scarf, NewtPit, LaikaPaw, DigbyPit,
    FloorDisc,  ## the floor again, for a piece that turns over
    MiraPit, MiraRim, Plain

  Pair* = array[2, uint32]   ## lit and in shade, 0xRRGGBB

const
  Common: array[30, Pair] = [
    [0xF0CF98'u32, 0x9A6FB4'u32],
    [0xE6BD7F'u32, 0x8D5FA6'u32],
    [0xF7E2B8'u32, 0xAB84C4'u32],
    [0xD48A52'u32, 0x8A3B5C'u32],
    [0xE9C58C'u32, 0x8F659C'u32],
    [0xA06A3C'u32, 0x5A2A42'u32],
    [0x9DB2CF'u32, 0x4F5DA0'u32],
    [0x7F95BA'u32, 0x3F4A88'u32],
    [0xCDDAE8'u32, 0x7A87C0'u32],
    [0xA8ECEC'u32, 0x3C78B4'u32],
    [0xA78BE0'u32, 0x5636A0'u32],
    [0xF6BD2E'u32, 0xC0692C'u32],
    [0xC98A2C'u32, 0x6D3340'u32],
    [0xE8C640'u32, 0x9A6A2A'u32],
    [0xD3DDE8'u32, 0x5C6694'u32],
    [0x676C8A'u32, 0x2F2F54'u32],
    [0xB4A93C'u32, 0x3F5B4A'u32],
    [0x86862F'u32, 0x2E4548'u32],
    [0x8FAE4A'u32, 0x2F5A50'u32],
    [0x5FA38A'u32, 0x235063'u32],
    [0xF0B52E'u32, 0xA8562E'u32],
    [0xFFF4DA'u32, 0xB79FD8'u32],
    [0xF2B27C'u32, 0xB0586C'u32],
    [0x8F4E30'u32, 0x4A1F38'u32],
    [0x7A4A78'u32, 0x43235E'u32],
    [0x4B3F6B'u32, 0x241A42'u32],
    [0xFFE08A'u32, 0xFFA53C'u32],
    [0xFFFFFF'u32, 0xD9D2F2'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32]]
  DigbyInks: array[18, Pair] = [
    [0xA26846'u32, 0x673C34'u32],
    [0xE8B888'u32, 0xAA735A'u32],
    [0xC09694'u32, 0x7C5064'u32],
    [0xDDE44A'u32, 0x93AC3A'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xFFF3D6'u32, 0xBFA6D6'u32],
    [0xD6E0EA'u32, 0x66709E'u32],
    [0xF6BD2E'u32, 0xB8702A'u32],
    [0x94522F'u32, 0x54283A'u32],
    [0x9A935C'u32, 0x565848'u32],
    [0xF2B631'u32, 0xB0682A'u32],
    [0x5F9C4E'u32, 0x2C5A48'u32],
    [0x4B3F6B'u32, 0x241A42'u32],
    [0x676C8A'u32, 0x2F2F54'u32],
    [0xF4E2B8'u32, 0xA8859A'u32],
    [0xFFF6DE'u32, 0xEFDDCF'u32],
    [0xFFE9A0'u32, 0xFFB84A'u32],
    [0xFFDB4C'u32, 0xE0962E'u32]]
  HalleyInks: array[15, Pair] = [
    [0xF9BF8E'u32, 0xD98A5E'u32],
    [0xFFBD22'u32, 0xE87416'u32],
    [0xFFF3DC'u32, 0xB79BE6'u32],
    [0xFFB91C'u32, 0xD4681A'u32],
    [0x553690'u32, 0x28145A'u32],
    [0xFF9629'u32, 0xC4541A'u32],
    [0xFF9629'u32, 0xC4541A'u32],
    [0x45275F'u32, 0x1D0C3A'u32],
    [0xA85C2C'u32, 0x64303A'u32],
    [0xF6BC30'u32, 0xB9721C'u32],
    [0x4A2B9C'u32, 0x24105C'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x6F48D6'u32, 0x351A90'u32],
    [0xFFF6DA'u32, 0xFFB52E'u32],
    [0xF5861A'u32, 0xB94814'u32]]
  KhepInks: array[9, Pair] = [
    [0xE2973A'u32, 0x9A541F'u32],
    [0xFFD25E'u32, 0xCF8A26'u32],
    [0x14614C'u32, 0x07302F'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xFFF0CF'u32, 0xD0A878'u32],
    [0x4A2F3A'u32, 0x23121F'u32],
    [0x7D4526'u32, 0x46231C'u32],
    [0xFFE9B4'u32, 0xDCA95A'u32],
    [0xFFF6E2'u32, 0xCDB0A0'u32]]
  KhepBallInks: array[13, Pair] = [
    [0x43369A'u32, 0x1F1652'u32],
    [0xFFD65A'u32, 0xFFB32E'u32],
    [0xF2AB3E'u32, 0xA8661F'u32],
    [0xFFF0CF'u32, 0xD0A878'u32],
    [0xA8623A'u32, 0x5F3526'u32],
    [0xB9BFE0'u32, 0x6C719F'u32],
    [0x1F8A66'u32, 0x0D4440'u32],
    [0xFFDC55'u32, 0xDC9A24'u32],
    [0xF0963C'u32, 0xA8571F'u32],
    [0xCBB4F7'u32, 0x7D60C8'u32],
    [0xC9CDEC'u32, 0x7D82B8'u32],
    [0x4A2F3A'u32, 0x23121F'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32]]
  LaikaInks: array[12, Pair] = [
    [0xE2A35C'u32, 0xB06A38'u32],
    [0x7B4A30'u32, 0x4A2A24'u32],
    [0xFFF3DA'u32, 0xCFB3A0'u32],
    [0x43D37F'u32, 0x1B8258'u32],
    [0x4A3A63'u32, 0x21153C'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xE9EDF4'u32, 0x737CA6'u32],
    [0xFFC53A'u32, 0xC07A24'u32],
    [0xC9F6D6'u32, 0x7CCBA6'u32],
    [0xE48CBC'u32, 0xA2528C'u32],
    [0xFFFDF0'u32, 0xD8D2EA'u32],
    [0xE6EE58'u32, 0xACB03C'u32]]
  SputnikInks: array[12, Pair] = [
    [0xE9EDF4'u32, 0x737CA6'u32],
    [0xFFC53A'u32, 0xC07A24'u32],
    [0x4A3A63'u32, 0x21153C'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x43D37F'u32, 0x1B8258'u32],
    [0xFFF3DA'u32, 0xCFB3A0'u32],
    [0xFFFDF0'u32, 0xC9C4E0'u32],
    [0xE6EE58'u32, 0xACB03C'u32],
    [0xF7D69A'u32, 0xC79C68'u32],
    [0xFFF2A8'u32, 0xFFBE46'u32],
    [0xFFC63E'u32, 0xFF9228'u32],
    [0x3D2F74'u32, 0x1E1446'u32]]
  MiraInks: array[9, Pair] = [
    [0xF9ECFF'u32, 0xDCC6FB'u32],
    [0xCFAEF9'u32, 0x9A7CE0'u32],
    [0xDD76F6'u32, 0xA04FD6'u32],
    [0x32195A'u32, 0x190B38'u32],
    [0xFFF5EA'u32, 0xD2BFE8'u32],
    [0xF5C13C'u32, 0xB8742A'u32],
    [0xF28CFF'u32, 0xA950DC'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32]]
  MossInks: array[16, Pair] = [
    [0xC3CD74'u32, 0x778F4A'u32],
    [0xD09A54'u32, 0x9C6242'u32],
    [0x4A2A38'u32, 0x2A1430'u32],
    [0xB2E04A'u32, 0x5FAE46'u32],
    [0x6CBC3A'u32, 0x23724A'u32],
    [0xA56C42'u32, 0x62382F'u32],
    [0xFFF5E2'u32, 0xDFD0C4'u32],
    [0xF8BB30'u32, 0xD6832A'u32],
    [0xF6BC30'u32, 0xA6502C'u32],
    [0x6352D2'u32, 0x33228E'u32],
    [0xEEDCB4'u32, 0xA89878'u32],
    [0xB084FF'u32, 0x6A3CC4'u32],
    [0xE6BF6C'u32, 0xA06C3A'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32],
    [0xF8E8BC'u32, 0xCCA874'u32]]
  NewtInks: array[15, Pair] = [
    [0x9298FF'u32, 0x615CE4'u32],
    [0xFFC935'u32, 0xCC8A2C'u32],
    [0xFFF2D6'u32, 0xD6B9C4'u32],
    [0x5CBD54'u32, 0x1D6D50'u32],
    [0xC67C3C'u32, 0x81434A'u32],
    [0xA9805C'u32, 0x5F3B55'u32],
    [0xFFC634'u32, 0xB56A2C'u32],
    [0xD3B0FF'u32, 0x9A72F0'u32],
    [0xFFFBEA'u32, 0xC8B4E4'u32],
    [0xFFF6DC'u32, 0xD9C6F0'u32],
    [0x45275F'u32, 0x1D0C3A'u32],
    [0xFFD943'u32, 0xDE9A26'u32],
    [0xA9A2C8'u32, 0x5F5494'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32]]
  NoxInks: array[5, Pair] = [
    [0x8F7CF8'u32, 0x231872'u32],
    [0xFFF8EA'u32, 0xF0DCC6'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xFFE9AE'u32, 0xCF9448'u32],
    [0x4A38B0'u32, 0x130B3E'u32]]
  ThumpInks: array[9, Pair] = [
    [0xFFF0CF'u32, 0xD8A672'u32],
    [0xC0C29F'u32, 0x747D63'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xFAC93C'u32, 0xC2822A'u32],
    [0x9A5A34'u32, 0x5C3030'u32],
    [0xFFF7E4'u32, 0xD6C4A4'u32],
    [0x3A2634'u32, 0x1C1020'u32],
    [0xA5C544'u32, 0x4C7F3C'u32],
    [0xFFD54A'u32, 0xE09A2A'u32]]
  MoonInks: array[4, Pair] = [
    [0xFFF0CF'u32, 0xA98FDC'u32],
    [0xFFFFFF'u32, 0xD9D2F2'u32],
    [0xF6BD2E'u32, 0xC0692C'u32],
    [0x2A0F3A'u32, 0x2A0F3A'u32]]
  CrabInks: array[13, Pair] = [
    [0x93A4C6'u32, 0x4A5598'u32],
    [0x7FA593'u32, 0x2C555C'u32],
    [0xEEB550'u32, 0x94563C'u32],
    [0x74503C'u32, 0x3F1C3C'u32],
    [0xFFEAC0'u32, 0xB07AA8'u32],
    [0xFFFFFF'u32, 0xC4B4EA'u32],
    [0xFFF4DA'u32, 0xB79FD8'u32],
    [0xB99CF4'u32, 0x6A48B8'u32],
    [0xFFD65A'u32, 0xC07A44'u32],
    [0x6BA08E'u32, 0x26555F'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xE6C793'u32, 0x8A5B78'u32],
    [0xC0C6D6'u32, 0x6A70AB'u32]]
  WarmCrabInks: array[13, Pair] = [
    [0xD2B189'u32, 0x84609A'u32],
    [0xB0A546'u32, 0x415B4A'u32],
    [0xEEB550'u32, 0x94563C'u32],
    [0x74503C'u32, 0x3F1C3C'u32],
    [0xFFEAC0'u32, 0xB07AA8'u32],
    [0xFFFFFF'u32, 0xC4B4EA'u32],
    [0xFFF4DA'u32, 0xB79FD8'u32],
    [0xB99CF4'u32, 0x6A48B8'u32],
    [0xFFD65A'u32, 0xC07A44'u32],
    [0x9AAE46'u32, 0x35533F'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0xE6C793'u32, 0x8A5B78'u32],
    [0xDCC590'u32, 0x92709A'u32]]
  StoneInks: array[23, Pair] = [
    [0xEFD8AC'u32, 0xA07AB8'u32],
    [0xBCCBE2'u32, 0x6D7BB8'u32],
    [0xDCB27C'u32, 0x87599F'u32],
    [0x8EA3C8'u32, 0x47529A'u32],
    [0xF2BB3A'u32, 0xBB6A2E'u32],
    [0xB8823A'u32, 0x663344'u32],
    [0xB0A546'u32, 0x415B4A'u32],
    [0x7FA593'u32, 0x2C555C'u32],
    [0x8F9F40'u32, 0x35533F'u32],
    [0x6BA08E'u32, 0x26555F'u32],
    [0xD2B189'u32, 0x84609A'u32],
    [0x93A4C6'u32, 0x4A5598'u32],
    [0x9C6C42'u32, 0x54304A'u32],
    [0xE0B878'u32, 0x94607C'u32],
    [0xCF7F4A'u32, 0x86385A'u32],
    [0x8F7FC6'u32, 0x49348C'u32],
    [0xF0DFC0'u32, 0xA98BC0'u32],
    [0xA98FE2'u32, 0x5A39A8'u32],
    [0xA9DCE8'u32, 0x4A78BC'u32],
    [0x86BCD8'u32, 0x3F64A8'u32],
    [0xB8703C'u32, 0x58395F'u32],
    [0xD9C9D6'u32, 0x8570AA'u32],
    [0xC98A4A'u32, 0x7A3B52'u32]]
  GongInks: array[4, Pair] = [
    [0xD2B189'u32, 0x84609A'u32],
    [0xA8732F'u32, 0x5C2B44'u32],
    [0xC08A3A'u32, 0x7A3F3C'u32],
    [0xE9B444'u32, 0xA65A30'u32]]
  PetalInks: array[1, Pair] = [
    [0xB8823A'u32, 0x663344'u32]]
  LeavesInks: array[1, Pair] = [
    [0xA9AD45'u32, 0x3F6153'u32]]
  LifeInks: array[6, Pair] = [
    [0xE8B23C'u32, 0x9C5A4A'u32],
    [0x4A2F52'u32, 0x2C1A3A'u32],
    [0xFFF8E6'u32, 0xB9A6DC'u32],
    [0xFFEFB0'u32, 0xFFEFB0'u32],
    [0x8A5A3C'u32, 0x54304A'u32],
    [0xFFFAEA'u32, 0xFFFAEA'u32]]
  StandsInks: array[24, Pair] = [
    [0x5B6594'u32, 0x2B2C5E'u32],
    [0x80535F'u32, 0x42224B'u32],
    [0x6470A0'u32, 0x31346C'u32],
    [0x8D5E5A'u32, 0x4C284F'u32],
    [0x5D689A'u32, 0x2F3167'u32],
    [0x825450'u32, 0x482549'u32],
    [0x909EC8'u32, 0x474F90'u32],
    [0xBF8F6D'u32, 0x6D3D66'u32],
    [0x6B76A6'u32, 0x363A77'u32],
    [0x986A5E'u32, 0x553055'u32],
    [0x8794C0'u32, 0x434A8A'u32],
    [0xB18365'u32, 0x673962'u32],
    [0x7480B0'u32, 0x373B79'u32],
    [0x9F6F60'u32, 0x583156'u32],
    [0x4C527E'u32, 0x24244C'u32],
    [0x66475F'u32, 0x351D44'u32],
    [0x7682B1'u32, 0x383C7A'u32],
    [0xA27261'u32, 0x5A3257'u32],
    [0x8A97C2'u32, 0x454C8D'u32],
    [0xB98A68'u32, 0x6A3B64'u32],
    [0x4A3A72'u32, 0x2A1D4C'u32],
    [0x4A3A72'u32, 0x2A1D4C'u32],
    [0xD9A23A'u32, 0x9A5535'u32],
    [0xD9A23A'u32, 0x9A5535'u32]]
  WorksInks: array[7, Pair] = [
    [0xDBA136'u32, 0x9D542F'u32],
    [0x6A5589'u32, 0x33275A'u32],
    [0x2A1E47'u32, 0x181130'u32],
    [0xB0989A'u32, 0x68518A'u32],
    [0xC08A35'u32, 0x6B3645'u32],
    [0xE6DCF6'u32, 0x9D92D6'u32],
    [0x5D4497'u32, 0x30235F'u32]]
  AroundInks: array[17, Pair] = [
    [0xA391B6'u32, 0x75639A'u32],
    [0x7D8A4E'u32, 0x33524F'u32],
    [0xB5A7BD'u32, 0x635590'u32],
    [0xD8CCD0'u32, 0x8576AB'u32],
    [0xD8CFF0'u32, 0xA196D6'u32],
    [0xF6EEFA'u32, 0xB9ACE2'u32],
    [0xDBA136'u32, 0x9D542F'u32],
    [0x6A5589'u32, 0x33275A'u32],
    [0x3F367C'u32, 0x211B50'u32],
    [0x99653F'u32, 0x522848'u32],
    [0x6C8B54'u32, 0x2A4A55'u32],
    [0xF0D9A2'u32, 0xC2927A'u32],
    [0xB4744F'u32, 0x693251'u32],
    [0xE2D2B0'u32, 0x967DA6'u32],
    [0xB5875B'u32, 0x68406B'u32],
    [0x2F2350'u32, 0x181130'u32],
    [0x708046'u32, 0x2D4A4B'u32]]
  CrowdInks: array[8, Pair] = [
    [0xC9AD93'u32, 0x7B5A8A'u32],
    [0xD9CFD6'u32, 0x8A7BB0'u32],
    [0x86A2BD'u32, 0x44598F'u32],
    [0x86A2BD'u32, 0x44598F'u32],
    [0xDCB768'u32, 0x86505C'u32],
    [0xCFA391'u32, 0x87608A'u32],
    [0x4A3654'u32, 0x281B3E'u32],
    [0xD6CCD6'u32, 0x8A7BB0'u32]]
  GuestInks: array[12, Pair] = [
    [0x9A6C4C'u32, 0x583048'u32],
    [0xFFFFFF'u32, 0x888888'u32],
    [0xFFFFFF'u32, 0x888888'u32],
    [0xFFD97E'u32, 0xC98A5A'u32],
    [0x5A4468'u32, 0x33244E'u32],
    [0xD8C9A6'u32, 0x8F7AA4'u32],
    [0xE3D3B8'u32, 0x9880AE'u32],
    [0xFFFFFF'u32, 0x888888'u32],
    [0xE9DFC8'u32, 0xA997C4'u32],
    [0xC08A4A'u32, 0x70404C'u32],
    [0xE2D6C0'u32, 0x9A86B0'u32],
    [0xF2E8D6'u32, 0xF2E8D6'u32]]
  PaperInks: array[1, Pair] = [
    [0xF4EAD8'u32, 0xC6BAE0'u32]]
  SailsInks: array[8, Pair] = [
    [0xFFFFFF'u32, 0x8888AA'u32],
    [0xFFFFFF'u32, 0x8888AA'u32],
    [0xFFFFFF'u32, 0x8888AA'u32],
    [0xFFFFFF'u32, 0x8888AA'u32],
    [0xFFFFFF'u32, 0x8888AA'u32],
    [0x5A4A68'u32, 0x33264E'u32],
    [0xC08A35'u32, 0x6B3645'u32],
    [0xFFFFFF'u32, 0x8888AA'u32]]
  OwlInks: array[5, Pair] = [
    [0x77659A'u32, 0x3F3468'u32],
    [0x77659A'u32, 0x3F3468'u32],
    [0xDBA136'u32, 0x9D542F'u32],
    [0x6A588F'u32, 0x382E60'u32],
    [0x6A588F'u32, 0x382E60'u32]]
  RubbleInks: array[1, Pair] = [
    [0xE9DFCE'u32, 0x8D79B6'u32]]
  LumpInks: array[1, Pair] = [
    [0xFFFFFF'u32, 0x888888'u32]]
  MoundInks: array[5, Pair] = [
    [0x9A6440'u32, 0x54303E'u32],
    [0x7C4A38'u32, 0x412444'u32],
    [0xECCA94'u32, 0x93659C'u32],
    [0xC3D0E4'u32, 0x5F6AAC'u32],
    [0xD9A08E'u32, 0x94605E'u32]]
  AppleInks: array[8, Pair] = [
    [0xFFD943'u32, 0xDE9A26'u32],
    [0xA9805C'u32, 0x5F3B55'u32],
    [0x5CBD54'u32, 0x1D6D50'u32],
    [0x9298FF'u32, 0x615CE4'u32],
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32],
    [0xFFF2D6'u32, 0xD6B9C4'u32],
    [0x45275F'u32, 0x1D0C3A'u32]]
  PebbleInks: array[2, Pair] = [
    [0xE6DCD2'u32, 0x9180B4'u32],
    [0xB193A6'u32, 0x5A4684'u32]]
  CrescentInks: array[3, Pair] = [
    [0xCDBBFF'u32, 0x8062E8'u32],
    [0xFFFBF0'u32, 0xEADBD0'u32],
    [0x6F4FE0'u32, 0x32209A'u32]]
  BouncyBallInks: array[2, Pair] = [
    [0xDCEA4E'u32, 0x9FB443'u32],
    [0xB457D2'u32, 0x7638A6'u32]]
  FallenPianoInks: array[6, Pair] = [
    [0x46345F'u32, 0x2C2048'u32],
    [0xFFF3DA'u32, 0xC4B0D8'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xD9B673'u32, 0x7C5060'u32],
    [0xA86F42'u32, 0x5A2A42'u32],
    [0x2C2040'u32, 0x180F28'u32]]
  NoticeInks: array[6, Pair] = [
    [0xF3DFB0'u32, 0xC3A294'u32],
    [0xCFB383'u32, 0x8C6A78'u32],
    [0xB98A58'u32, 0x64384E'u32],
    [0xA06A3C'u32, 0x5A2A42'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0x5B3350'u32, 0x34193A'u32]]
  KickBootInks: array[5, Pair] = [
    [0xA8623A'u32, 0x4F2444'u32],
    [0x43294A'u32, 0x20122C'u32],
    [0xC98A4C'u32, 0x6A3850'u32],
    [0xF6E6C4'u32, 0xA98CC4'u32],
    [0xF0B832'u32, 0x9A4F2E'u32]]
  OpenUmbrellaInks: array[8, Pair] = [
    [0xF7CB3C'u32, 0xC4782C'u32],
    [0xF6E8C8'u32, 0xA88CC4'u32],
    [0xC6CFE2'u32, 0x59639A'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xFFF2D2'u32, 0xC09A8E'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0xF7CB3C'u32, 0xC4782C'u32],
    [0xF7CB3C'u32, 0xC4782C'u32]]
  CanopyInks: array[8, Pair] = [
    [0xB9AB68'u32, 0x65556A'u32],
    [0xF6E8C8'u32, 0xA88CC4'u32],
    [0x8C62AC'u32, 0x4C2F80'u32],
    [0xB26A3A'u32, 0x5C2A40'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0xF2B838'u32, 0xA8562E'u32],
    [0x74AC86'u32, 0x2F6066'u32]]
  FlyingLetterInks: array[8, Pair] = [
    [0xB26A3A'u32, 0x5C2A40'u32],
    [0xF0B832'u32, 0x9A4F2E'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0x8A3F84'u32, 0x4C1F5C'u32],
    [0x54406E'u32, 0x27193F'u32],
    [0x9D86D4'u32, 0x5D4A9C'u32],
    [0xB26A3A'u32, 0x5C2A40'u32],
    [0xB26A3A'u32, 0x5C2A40'u32]]
  LetterSealInks: array[8, Pair] = [
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32],
    [0xFFF8E8'u32, 0xB8A6DC'u32]]
  FlyingSpineInks: array[8, Pair] = [
    [0x62B04E'u32, 0x1C5C52'u32],
    [0xFFF0CC'u32, 0xC2A2BE'u32],
    [0xF58BE0'u32, 0xA43C9E'u32],
    [0xF2B838'u32, 0xA8562E'u32],
    [0x62B04E'u32, 0x1C5C52'u32],
    [0x62B04E'u32, 0x1C5C52'u32],
    [0x62B04E'u32, 0x1C5C52'u32],
    [0x62B04E'u32, 0x1C5C52'u32]]
  GoldenPrintInks: array[1, Pair] = [
    [0xFFD75E'u32, 0xD58A3E'u32]]
  PalmPrintInks: array[1, Pair] = [
    [0x5B4694'u32, 0x33215F'u32]]
  FlyingBowlInks: array[4, Pair] = [
    [0xF7ECD4'u32, 0xA492C6'u32],
    [0x5E3A72'u32, 0x331D4C'u32],
    [0xFFAB2E'u32, 0xE9953A'u32],
    [0xB0743E'u32, 0x5E2E42'u32]]
  JetFlameInks: array[2, Pair] = [
    [0xFF8A1C'u32, 0xFF8A1C'u32],
    [0xFFF0A0'u32, 0xFFF0A0'u32]]
  ScarfInks: array[3, Pair] = [
    [0x4FD8FF'u32, 0x1F74E6'u32],
    [0x1F74E6'u32, 0x0B2F86'u32],
    [0xFFF5DE'u32, 0xB79BE6'u32]]
  NewtPitInks: array[2, Pair] = [
    [0xB59AA6'u32, 0x5C4688'u32],
    [0x7A6796'u32, 0x3A2C66'u32]]
  LaikaPawInks: array[2, Pair] = [
    [0xD9C6B8'u32, 0x5C4688'u32],
    [0xB9A8AC'u32, 0x78669F'u32]]
  DigbyPitInks: array[1, Pair] = [
    [0xA9714A'u32, 0x5C3346'u32]]
  MiraPitInks: array[1, Pair] = [
    [0xCFC0B2'u32, 0x6C5C96'u32]]
  MiraRimInks: array[1, Pair] = [
    [0x4FD8FF'u32, 0x1F74E6'u32]]

func tones*(pairs: openArray[Pair]): seq[Tones] =
  result = newSeqOfCap[Tones](len(pairs))
  for p in pairs:
    add result, Tones(light: Color(p[0] shl 8 or 0xFF),
      shade: Color(p[1] shl 8 or 0xFF))

proc lookOf*(m: Material): Look =
  ## What to give `openLook`.
  case m
  of Digby: Look(inks: tones(DigbyInks), shader: "digby", sides: @[4], lift: 1)
  of Halley: Look(inks: tones(HalleyInks), shader: "halley", sides: @[11],
      lift: 1)
  of Khep: Look(inks: tones(KhepInks), shader: "khep", sides: @[3], lift: 1)
  of KhepBall: Look(inks: tones(KhepBallInks), shader: "khepball",
      sides: @[12], lift: 1)
  of Laika: Look(inks: tones(LaikaInks), shader: "laika", moves: true,
      sides: @[5], lift: 1)
  of Sputnik: Look(inks: tones(SputnikInks), shader: "sputnik", moves: true,
      sides: @[3], lift: 1)
  of Mira: Look(inks: tones(MiraInks), shader: "mira", sides: @[7, 8], lift: 1)
  of Moss: Look(inks: tones(MossInks), shader: "moss", sides: @[13, 14],
      lift: 1)
  of Newt: Look(inks: tones(NewtInks), shader: "newt", sides: @[13, 14],
      lift: 1)
  of Nox: Look(inks: tones(NoxInks), shader: "nox", sides: @[2], lift: 1)
  of Thump: Look(inks: tones(ThumpInks), shader: "thump", sides: @[2], lift: 1)
  of Moon: Look(inks: tones(MoonInks), shader: "moon",
      pen: Pen(width: 1.35, thin: 0.5))
  of Tower: Look(inks: tones(Common), shader: "tower", sides: @[28, 29],
      pen: Pen(width: 1.25))
  of Core: Look(inks: tones(Common), shader: "core", sides: @[28, 29],
      pen: Pen(width: 1.25))
  of Crab: Look(inks: tones(CrabInks), shader: "crab", sides: @[10])
  of WarmCrab: Look(inks: tones(WarmCrabInks), shader: "crab", sides: @[10])
  of Floor: Look(inks: tones(Common), shader: "floor", plain: true, calm: 1,
      rays: true, hasPen: false, opens: true)
  of FloorDisc: Look(inks: tones(Common), shader: "floor", mover: "floorturn",
      plain: true, calm: 1, rays: true, hasPen: false)
  of Stone: Look(inks: tones(StoneInks), shader: "stone", plain: true,
      calm: 0.35, pen: Pen(width: 0.95))
  of Coil: Look(inks: tones(StoneInks), shader: "stone", plain: true,
      calm: 0.35, pen: Pen(width: 0.75))
  of Snail: Look(inks: tones(StoneInks), shader: "stone", plain: true,
      calm: 0.35, pen: Pen(width: 0.7))
  of Gong: Look(inks: tones(GongInks), shader: "gong", plain: true,
      moves: true, calm: 0.2, pen: Pen(width: 0.95))
  of Petal: Look(inks: tones(PetalInks), shader: "petal", plain: true,
      moves: true, calm: 0.15, pen: Pen(width: 0.75))
  of Leaves: Look(inks: tones(LeavesInks), shader: "leaves", plain: true,
      moves: true, calm: 0.15, twoSided: true, hasPen: false)
  of Life: Look(inks: tones(LifeInks), shader: "life", plain: true,
      moves: true, twoSided: true, pen: Pen(width: 0.5))
  of Stands: Look(inks: tones(StandsInks), shader: "stands", plain: true,
      moves: true, calm: 0.5, pen: Pen(width: 0.8))
  of Works: Look(inks: tones(WorksInks), shader: "works", plain: true,
      calm: 0.3, reach: 400, pen: Pen(width: 0.9))
  of Around: Look(inks: tones(AroundInks), shader: "around", plain: true,
      moves: true, calm: 0.25, reach: 400, pen: Pen(width: 0.8))
  of Crowd: Look(inks: tones(CrowdInks), shader: "crowd", plain: true,
      moves: true, calm: 0.35, cheap: true, cheapHeight: 0.6, hasPen: false)
  of Guest: Look(inks: tones(GuestInks), shader: "guest", plain: true,
      moves: true, calm: 0.35, twoSided: true, cheap: true, cheapHeight: 0.9, hasPen:
      false)
  of Paper: Look(inks: tones(PaperInks), shader: "paper", plain: true,
      moves: true, twoSided: true, cheap: true, cheapHeight: 0.6, hasPen: false)
  of Sails: Look(inks: tones(SailsInks), shader: "sails", plain: true,
      moves: true, calm: 0.4, twoSided: true, hasPen: false)
  of Owl: Look(inks: tones(OwlInks), shader: "owl", plain: true, moves: true,
      calm: 0.3, twoSided: true, cheap: true, cheapHeight: 0.4, hasPen: false)
  of Rubble: Look(inks: tones(RubbleInks), shader: "rubble", plain: true,
      lift: 0.5, pen: Pen(width: 0.85))
  of Lump: Look(inks: tones(LumpInks), shader: "lump", plain: true,
      lift: 0.7, pen: Pen(width: 0.7))
  of Bit: Look(inks: tones(DigbyInks), shader: "bit", plain: true, sides:
      @[4], lift: 1)
  of Mound: Look(inks: tones(MoundInks), shader: "mound", moves: true, lift: 1,
      pen: Pen(width: 0.8))
  of Acorn: Look(inks: tones(MossInks), shader: "acorn", sides: @[13, 14],
      lift: 1)
  of Seed: Look(inks: tones(MossInks), shader: "seed", moves: true,
      sides: @[13, 14], lift: 1)
  of Flower: Look(inks: tones(MossInks), shader: "flower", moves: true,
      sides: @[13, 14], lift: 1)
  of Hedge: Look(inks: tones(MossInks), shader: "hedge", moves: true,
      sides: @[13, 14], lift: 1)
  of Bramble: Look(inks: tones(MossInks), shader: "bramble", moves: true,
      sides: @[13, 14], lift: 1)
  of Oak: Look(inks: tones(MossInks), shader: "oak", moves: true,
      sides: @[13, 14], lift: 1)
  of Bird: Look(inks: tones(MossInks), shader: "bird", moves: true, lift: 1)
  of Apple: Look(inks: tones(AppleInks), shader: "apple", sides: @[4, 5],
      lift: 1)
  of Pebble: Look(inks: tones(PebbleInks), lift: 0.3, pen: Pen(width: 1))
  of Crescent: Look(inks: tones(CrescentInks), shader: "crescent",
      plain: true, lift: 1)
  of Shard: Look(inks: tones(MiraInks), shader: "shard", sides: @[7, 8],
      lift: 1)
  of BouncyBall: Look(inks: tones(BouncyBallInks), shader: "ball",
      plain: true, lift: 1, pen: Pen(width: 1.6, thin: 0.75))
  of FallenPiano: Look(inks: tones(FallenPianoInks), shader: "worn_piano",
      lift: 1, pen: Pen(width: 1.7, thin: 0.75))
  of FallenLid: Look(inks: tones(FallenPianoInks), shader: "worn_piano",
      lift: 1, pen: Pen(width: 1.5, thin: 0.75))
  of Notice: Look(inks: tones(NoticeInks), shader: "worn_eviction", lift: 1,
      pen: Pen(width: 1.5, thin: 0.75))
  of KickBoot: Look(inks: tones(KickBootInks), shader: "boot", plain: true,
      lift: 1, pen: Pen(width: 1.8, thin: 0.75))
  of OpenUmbrella: Look(inks: tones(OpenUmbrellaInks), shader: "sewn",
      lift: 1, pen: Pen(width: 1.1))
  of Canopy: Look(inks: tones(CanopyInks), shader: "sewn", moves: true,
      mover: "canopy", lift: 1, pen: Pen(width: 1.1))
  of RipCord: Look(inks: tones(CanopyInks), shader: "sewn", lift: 1,
      pen: Pen(width: 1.35, thin: 0.75))
  of FlyingLetter: Look(inks: tones(FlyingLetterInks), shader: "sewn",
      lift: 1, pen: Pen(width: 1.35, thin: 0.75))
  of LetterSeal: Look(inks: tones(LetterSealInks), shader: "sewn", lift: 1,
      pen: Pen(width: 1.6, thin: 0.75))
  of FlyingSpine: Look(inks: tones(FlyingSpineInks), shader: "sewn", lift: 1,
      pen: Pen(width: 1.35, thin: 0.75))
  of GoldenPrint: Look(inks: tones(GoldenPrintInks), shader: "shine",
      plain: true, lift: 1, pen: Pen(width: 1.35, thin: 0.75))
  of PalmPrint: Look(inks: tones(PalmPrintInks), lift: 1,
      pen: Pen(width: 1.35, thin: 0.75))
  of FlyingBowl: Look(inks: tones(FlyingBowlInks), shader: "dish",
      plain: true, lift: 1, pen: Pen(width: 1.35, thin: 0.75))
  of JetFlame: Look(inks: tones(JetFlameInks), shader: "flame", plain: true,
      lift: 1, pen: Pen(width: 1.35, thin: 0.75))
  of Scarf: Look(inks: tones(ScarfInks), shader: "scarf", moves: true,
      sides: @[0, 1], lift: 1)
  of NewtPit: Look(inks: tones(NewtPitInks), shader: "newtpit", plain: true,
      hasPen: false)
  of LaikaPaw: Look(inks: tones(LaikaPawInks), shader: "laikapaw",
      plain: true, hasPen: false)
  of DigbyPit: Look(inks: tones(DigbyPitInks), shader: "digbypit",
      plain: true, hasPen: false)
  of MiraPit: Look(inks: tones(MiraPitInks), shader: "mirapit",
      mover: "floorturn", plain: true,
      twoSided: true, hasPen: false)
  of MiraRim: Look(inks: tones(MiraRimInks), shader: "mirarim",
      mover: "floorturn", plain: true,
      sides: @[0], lift: 1, twoSided: true, hasPen: false)
  of Plain: Look(inks: tones(Common), sides: @[28, 29])
