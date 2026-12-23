## PNG and JPEG files into kit's `Image`.

import kit/ffi/stb
import kit/image
import failing

proc decodeImage*(bytes: string): Image {.raises.} =
  ## Decodes a PNG or JPEG file held in memory to RGBA, 8 bits per channel.
  ## Raises `FormatMismatch`. The caller closes the image.
  var w, h, channels = cint(0)
  let pixels = stbi_load_from_memory(cast[ptr uint8](readRawData(bytes)),
    cint(bytes.len), addr w, addr h, addr channels, 4)
  if pixels == nil:
    fail(FormatMismatch, "decode image: " & $stbi_failure_reason())
  result = Image(width: int(w), height: int(h), channels: 4,
    pixels: cast[nil pointer](pixels))
