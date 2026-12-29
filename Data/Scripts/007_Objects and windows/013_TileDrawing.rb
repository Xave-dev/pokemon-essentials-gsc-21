#===============================================================================
# Drawing on the 20x18 grid of tiles that makes up the screen. A tile is 16x16
# pixels, i.e. a Game Boy Color tile at double size.
#===============================================================================
module TileDrawing
  TILE_SIZE     = 16
  # Pixels between the y coordinate given to a text and the top of its letters.
  TEXT_Y_OFFSET = 8
  BLACK         = Color.new(0, 0, 0)
  WHITE         = Color.new(248, 248, 248)
  RED           = Color.new(248, 0, 0)
  BLUE          = Color.new(0, 0, 248)
end

# Each element of textpos is [text, tile x, tile y, align, color].
def pbDrawTileText(bitmap, textpos)
  size = TileDrawing::TILE_SIZE
  textpos.map! do |t|
    [t[0], (t[1] * size).to_i, (t[2] * size).to_i - TileDrawing::TEXT_Y_OFFSET, t[3] || :left, t[4] || TileDrawing::BLACK]
  end
  pbDrawTextPositions(bitmap, textpos)
end

# Shortens a text so that it isn't wider than the given number of pixels.
def pbCropText(bitmap, text, max_width, ellipsis = "…")
  return text if bitmap.text_size(text).width <= max_width
  ellipsis = "..." if bitmap.text_size(ellipsis).width > 24
  max_width -= bitmap.text_size(ellipsis).width
  text = text[0...-1] while text.length > 0 && bitmap.text_size(text).width > max_width
  return text.rstrip + ellipsis
end

# Splits a text into lines that aren't wider than the given number of pixels.
def pbSplitTextIntoLines(bitmap, text, max_width)
  ret = []
  text.split("\n").each do |paragraph|
    line = ""
    paragraph.split(" ").each do |word|
      new_line = (line.empty?) ? word : line + " " + word
      if !line.empty? && bitmap.text_size(new_line).width > max_width
        ret.push(line)
        line = word
      else
        line = new_line
      end
    end
    ret.push(line)
  end
  return ret
end

# Draws a text over several lines. The lines are double spaced if there is
# enough room for that.
def pbDrawTileParagraph(bitmap, text, tile_x, tile_y, tiles_wide, tiles_high)
  pbSetSystemFont(bitmap)
  lines = pbSplitTextIntoLines(bitmap, text, tiles_wide * TileDrawing::TILE_SIZE)
  if lines.length > tiles_high
    pbSetNarrowFont(bitmap)
    lines = pbSplitTextIntoLines(bitmap, text, tiles_wide * TileDrawing::TILE_SIZE)
  end
  spacing = (lines.length * 2 <= tiles_high + 1) ? 2 : 1
  lines = lines[0, tiles_high]
  pbDrawTileText(bitmap, lines.each_with_index.map { |line, i| [line, tile_x, tile_y + (i * spacing)] })
  pbSetSystemFont(bitmap)
end

# Draws a window frame. All values are in tiles.
def pbDrawTileFrame(bitmap, tile_x, tile_y, tiles_wide, tiles_high, skin = nil)
  size = TileDrawing::TILE_SIZE
  frame = Bitmap.new(skin || MessageConfig.pbGetSystemFrame)
  bitmap.fill_rect(tile_x * size, tile_y * size, tiles_wide * size, tiles_high * size, Color.new(0, 0, 0, 0))
  tiles_high.times do |j|
    src_y = (j == 0) ? 0 : (j == tiles_high - 1) ? 2 : 1
    tiles_wide.times do |i|
      src_x = (i == 0) ? 0 : (i == tiles_wide - 1) ? 2 : 1
      bitmap.blt((tile_x + i) * size, (tile_y + j) * size, frame,
                 Rect.new(src_x * size, src_y * size, size, size))
    end
  end
  frame.dispose
end

# Draws an HP bar, which is 9 tiles wide. x and y are in pixels.
def pbDrawHPBar(bitmap, x, y, hp, total_hp)
  pbDrawImagePositions(bitmap, [["Graphics/UI/hp_bar", x, y]])
  return if hp <= 0
  width = [((hp * 96 / total_hp.to_f) / 2).round * 2, 2].max
  zone = (hp <= (total_hp / 4).floor) ? 2 : (hp <= (total_hp / 2).floor) ? 1 : 0
  pbDrawImagePositions(bitmap, [["Graphics/UI/hp_bar_fill", x + 32, y, 0, zone * 16, width, 16]])
end

# Returns the abbreviated name of a Pokémon's status problem, or nil.
def pbGetStatusText(pkmn)
  return _INTL("FNT") if pkmn.fainted?
  case pkmn.status
  when :SLEEP     then return _INTL("SLP")
  when :POISON    then return _INTL("PSN")
  when :BURN      then return _INTL("BRN")
  when :PARALYSIS then return _INTL("PAR")
  when :FROZEN    then return _INTL("FRZ")
  end
  return nil
end

# Returns the text for a level, e.g. "Lv5".
def pbGetLevelText(level)
  return (level >= 100) ? level.to_s : "Λ" + level.to_s
end

# Returns [text, color] of a gender symbol.
def pbGetGenderText(gender)
  return ["♂", TileDrawing::BLUE] if gender == 0
  return ["♀", TileDrawing::RED] if gender == 1
  return ["", TileDrawing::BLACK]
end
