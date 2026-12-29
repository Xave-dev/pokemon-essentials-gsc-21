#===============================================================================
# Text entry screen
#===============================================================================
class PokemonEntryScene2
  UPPER = [
    "A B C D E F G H I",
    "J K L M N O P Q R",
    "S T U V W X Y Z  ",
    "- ? ! / . ,      "
  ]
  LOWER = [
    "a b c d e f g h i",
    "j k l m n o p q r",
    "s t u v w x y z  ",
    "× ( ) : ; [ ] κ Μ"
  ]
  BOX_UPPER = UPPER[0, 3] + ["× ( ) : ; [ ] κ Μ", "- ? ! ♂ ♀ / . , &"]
  BOX_LOWER = LOWER[0, 3] + ["é ' ñ á í ó ú ü 0", "1 2 3 4 5 6 7 8 9"]
  COLUMNS = 9
  # Tile x coordinates of the commands in the bottom row.
  COMMAND_X = [2, 9, 15]

  def pbStartScene(helptext, minlength, maxlength, initialText, subject = 0, pokemon = nil)
    @minlength = minlength
    @maxlength = maxlength
    @text      = (initialText || "").scan(/./m)
    @help_text = helptext
    @lower     = false
    # Boxes have more characters to choose from, and don't show an icon
    @is_box    = (subject == 4)
    @cursor_x  = 0
    @cursor_y  = 0
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    @sprites["bg"] = IconSprite.new(0, 0, @viewport)
    @sprites["bg"].setBitmap("Graphics/UI/Naming/" + ((@is_box) ? "bg_box" : "bg"))
    case subject
    when 1   # Player
      meta = GameData::PlayerMetadata.get($player.character_ID)
      @sprites["subject"] = TrainerWalkingCharSprite.new(pbGetPlayerCharset(meta.walk_charset, nil, true), @viewport)
    when 2   # Pokémon
      @sprites["subject"] = PokemonIconSprite.new(pokemon, @viewport) if pokemon
    when 3   # NPC
      @sprites["subject"] = TrainerWalkingCharSprite.new(pokemon.to_s, @viewport)
    end
    if @sprites["subject"]
      @sprites["subject"].x = 32
      @sprites["subject"].y = 24
    end
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
    @sprites["cursor"] = IconSprite.new(0, 0, @viewport)
    pbRefresh
    pbFadeInAndShow(@sprites)
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
    @sprites["cursor"].visible = (System.uptime * 4).to_i.even?
  end

  def characters
    return (@lower) ? BOX_LOWER : BOX_UPPER if @is_box
    return (@lower) ? LOWER : UPPER
  end

  def commands_row
    return characters.length
  end

  def pbRefresh
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    help_x = (@sprites["subject"]) ? 5 : 2
    help_lines = pbSplitTextIntoLines(overlay, @help_text, (19 - help_x) * 16)
    textpos = help_lines[0, (@is_box) ? 1 : 2].each_with_index.map { |line, i| [line, help_x, 2 + i] }
    # Entered text, with one line below each character
    text_x = [(20 - @maxlength) / 2, 5].min
    text_y = (@is_box) ? 4 : 5
    @maxlength.times do |i|
      if @text[i]
        textpos.push([@text[i], text_x + i, text_y])
      else
        pbDrawImagePositions(overlay, [["Graphics/UI/Naming/lines", (text_x + i) * 16, text_y * 16,
                                        (i == @text.length) ? 16 : 0, 0, 16, 16]])
      end
    end
    # Characters to choose from
    first_row = (@is_box) ? 6 : 8
    characters.each_with_index do |line, y|
      COLUMNS.times do |x|
        char = line[x * 2]
        textpos.push([char, 2 + (x * 2), first_row + (y * 2)]) if char && char != " "
      end
    end
    [(@lower) ? _INTL("UPPER") : _INTL("lower"), _INTL("DEL"), _INTL("END")].each_with_index do |cmd, i|
      textpos.push([cmd, COMMAND_X[i], 16])
    end
    pbDrawTileText(overlay, textpos)
    # Cursor
    if @cursor_y == commands_row
      @sprites["cursor"].setBitmap("Graphics/UI/Naming/cursor_big")
      @sprites["cursor"].x = (COMMAND_X[@cursor_x / 3] * 16) - ((@cursor_x / 3 == 0) ? 8 : 24)
      @sprites["cursor"].y = (16 * 16) - 8
    else
      @sprites["cursor"].setBitmap("Graphics/UI/Naming/cursor")
      @sprites["cursor"].x = ((2 + (@cursor_x * 2)) * 16) - 8
      @sprites["cursor"].y = ((first_row + (@cursor_y * 2)) * 16) - 8
    end
  end

  def pbMoveCursor
    in_commands = (@cursor_y == commands_row)
    if Input.repeat?(Input::UP)
      @cursor_y = (@cursor_y - 1) % (commands_row + 1)
    elsif Input.repeat?(Input::DOWN)
      @cursor_y = (@cursor_y + 1) % (commands_row + 1)
    elsif Input.repeat?(Input::LEFT)
      @cursor_x = (in_commands) ? (((@cursor_x / 3) - 1) % 3) * 3 : (@cursor_x - 1) % COLUMNS
    elsif Input.repeat?(Input::RIGHT)
      @cursor_x = (in_commands) ? (((@cursor_x / 3) + 1) % 3) * 3 : (@cursor_x + 1) % COLUMNS
    else
      return false
    end
    return true
  end

  def pbDeleteCharacter
    if @text.empty?
      pbPlayBuzzerSE
    else
      pbPlayCancelSE
      @text.pop
      pbRefresh
    end
  end

  # Returns whether the entered text is valid.
  def pbCanFinish?
    return @text.join.strip.length >= @minlength
  end

  def pbEntry
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if pbMoveCursor
        pbPlayCursorSE
        pbRefresh
      elsif Input.trigger?(Input::ACTION)
        pbPlayDecisionSE
        @lower = !@lower
        pbRefresh
      elsif Input.trigger?(Input::SPECIAL)
        @cursor_x = 6
        @cursor_y = commands_row
        pbPlayCursorSE
        pbRefresh
      elsif Input.repeat?(Input::BACK)
        pbDeleteCharacter
      elsif Input.trigger?(Input::USE)
        if @cursor_y == commands_row
          case @cursor_x / 3
          when 0
            pbPlayDecisionSE
            @lower = !@lower
            pbRefresh
          when 1
            pbDeleteCharacter
          when 2
            if pbCanFinish?
              pbSEPlay("GUI naming confirm")
              return @text.join.strip
            end
            pbPlayBuzzerSE
          end
        elsif @text.length >= @maxlength
          pbPlayBuzzerSE
        else
          pbPlayDecisionSE
          @text.push(characters[@cursor_y][@cursor_x * 2] || " ")
          if @text.length == @maxlength
            @cursor_x = 6
            @cursor_y = commands_row
          end
          pbRefresh
        end
      end
    end
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites)
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end
end

#===============================================================================
#
#===============================================================================
class PokemonEntry
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen(helptext, minlength, maxlength, initialText, mode = -1, pokemon = nil)
    @scene.pbStartScene(helptext, minlength, maxlength, initialText, mode, pokemon)
    ret = @scene.pbEntry
    @scene.pbEndScene
    return ret
  end
end

#===============================================================================
#
#===============================================================================
def pbEnterText(helptext, minlength, maxlength, initialText = "", mode = 0, pokemon = nil, nofadeout = false)
  ret = ""
  pbFadeOutIn(99999, nofadeout) do
    sscene = PokemonEntryScene2.new
    sscreen = PokemonEntry.new(sscene)
    ret = sscreen.pbStartScreen(helptext, minlength, maxlength, initialText, mode, pokemon)
  end
  return ret
end

def pbEnterPlayerName(helptext, minlength, maxlength, initialText = "", nofadeout = false)
  return pbEnterText(helptext, minlength, maxlength, initialText, 1, nil, nofadeout)
end

def pbEnterPokemonName(helptext, minlength, maxlength, initialText = "", pokemon = nil, nofadeout = false)
  return pbEnterText(helptext, minlength, maxlength, initialText, 2, pokemon, nofadeout)
end

def pbEnterNPCName(helptext, minlength, maxlength, initialText = "", id = 0, nofadeout = false)
  return pbEnterText(helptext, minlength, maxlength, initialText, 3, id, nofadeout)
end

def pbEnterBoxName(helptext, minlength, maxlength, initialText = "", nofadeout = false)
  return pbEnterText(helptext, minlength, maxlength, initialText, 4, nil, nofadeout)
end
