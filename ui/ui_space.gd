class_name UiSpace
extends RefCounted
## Every gap the screens leave between things, by what the gap is for. Change one here and every
## list, row and grid that leaves that gap follows.

const FLUSH := 0      # lines that read as one
const HAIR := 2       # a name and the line beneath it
const TIGHT := 4      # the lines of one card or row
const CLOSE := 6      # the items of a list, the cells of a grid
const GAP := 8        # things side by side in a row
const ROOMY := 10     # the parts of a card or a panel
const WIDE := 12      # the sections of a tab
const APART := 16     # columns
const SPREAD := 20    # the halves of a screen
