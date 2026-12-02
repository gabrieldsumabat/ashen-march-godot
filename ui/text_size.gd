class_name TextSize
extends RefCounted
## Every size of text the game writes, by what the text is for. Change a size here and every screen
## that writes that kind of text follows (the window's stretch scales them all together on top).

const FOOTNOTE := 11   # the small print under a talent or a skill
const FINE := 12       # hints, captions, counts on an item
const SMALL := 13      # second lines, the reason a button is greyed, a trader's aside
const COMPACT := 14    # dense lists: a row of the market, a line of the chronicle
const BODY := 15       # ordinary text and buttons
const LEAD := 16       # the first line of a card, a weapon's name on the HUD
const SUBHEAD := 17    # a section's heading inside a tab, a quest's or a work's name
const HEADING := 18    # a tab's own heading, a message across the HUD
const SECTION := 19    # a heading over a group of cards
const TITLE := 20      # the title bar, a map's name, a big button
const LARGE := 22      # the raid's clock, the inventory's title
const OVERLAY := 24    # the title of an overlay or a menu
const DISPLAY := 26    # a screen's own title, the name of the place you come into
const BANNER := 40     # "You fall." "You got out."
const MASTHEAD := 72   # ASHEN MARCH on the main menu
