## The text of one move, in the language `script` reads.

import ../../rig/moves

type
  MoveText* = object
    act*: Move
    text*: string

func says*(act: Move; text: string): MoveText = MoveText(act: act, text: text)
