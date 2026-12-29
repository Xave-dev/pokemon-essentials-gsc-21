#===============================================================================
# The Pokégear is made up of several cards. LEFT and RIGHT change between them.
# Each card is a scene that returns :previous, :next or nil (to close it all).
#===============================================================================
module PokegearCard
  # Adds the background of a card, and the arrow that points at its icon.
  def pbAddPokegearBackground(card)
    filename = "Graphics/UI/Pokegear/bg_#{card}"
    filename += "_f" if $player.female? && pbResolveBitmap(filename + "_f")
    @sprites["background"] = IconSprite.new(0, 0, @viewport)
    @sprites["background"].setBitmap(filename)
    @sprites["card_arrow"] = IconSprite.new(PokemonPokegearScreen.card_index * 32, 24, @viewport)
    @sprites["card_arrow"].setBitmap("Graphics/UI/Pokegear/arrow")
    @sprites["card_arrow"].z = 100
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    @sprites["overlay"].z = 50
    pbSetSystemFont(@sprites["overlay"].bitmap)
  end

  # Returns whether the player wants to leave the card, and where to.
  def pbPokegearInput
    if Input.trigger?(Input::BACK)
      pbPlayCloseMenuSE
      return true, nil
    elsif Input.trigger?(Input::LEFT) && PokemonPokegearScreen.can_change?(-1)
      pbPlayCursorSE
      return true, :previous
    elsif Input.trigger?(Input::RIGHT) && PokemonPokegearScreen.can_change?(1)
      pbPlayCursorSE
      return true, :next
    end
    return false, nil
  end

  # Draws one or two lines of text in the box at the bottom of a card.
  def pbDrawPokegearText(text)
    overlay = @sprites["overlay"].bitmap
    overlay.fill_rect(16, 208, 288, 64, Color.new(0, 0, 0, 0))
    lines = pbSplitTextIntoLines(overlay, text, 288)
    pbDrawTileText(overlay, lines[0, 2].each_with_index.map { |line, i| [line, 1, 14 + (i * 2)] })
  end
end

#===============================================================================
# Clock card
#===============================================================================
class PokemonPokegear_Scene
  include PokegearCard

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbStartScene
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    pbAddPokegearBackground("clock")
    pbRefresh
  end

  def pbRefresh
    time = pbGetTimeNow
    @last_minute = time.min
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    weekday = [_INTL("SUNDAY"), _INTL("MONDAY"), _INTL("TUESDAY"), _INTL("WEDNESDAY"),
               _INTL("THURSDAY"), _INTL("FRIDAY"), _INTL("SATURDAY")][time.wday]
    hour = time.hour % 12
    hour = 12 if hour == 0
    pbDrawTileText(overlay, [
      [_INTL("SWITCH→"), 16, 1, :center],
      [weekday, 10, 6, :center],
      [sprintf("%s %d:%02d", (time.hour < 12) ? _INTL("AM") : _INTL("PM"), hour, time.min), 10, 8, :center]
    ])
    pbDrawPokegearText(_INTL("Press any button to exit."))
  end

  def pbScene
    loop do
      Graphics.update
      Input.update
      pbUpdate
      pbRefresh if pbGetTimeNow.min != @last_minute
      leaving, ret = pbPokegearInput
      return ret if leaving
      if Input.trigger?(Input::USE)
        pbPlayCloseMenuSE
        return nil
      end
    end
  end

  def pbEndScene
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end
end

#===============================================================================
#
#===============================================================================
class PokemonPokegearScreen
  @@card_index = 0
  @@card_count = 1

  def self.card_index
    return @@card_index
  end

  def self.can_change?(direction)
    return (@@card_index + direction).between?(0, @@card_count - 1)
  end

  def initialize(scene = nil)
    @scene = scene
  end

  def pbStartScreen
    cards = []
    MenuHandlers.each_available(:pokegear_menu) { |_option, hash, _name| cards.push(hash) }
    @@card_index = 0
    @@card_count = cards.length
    loop do
      ret = cards[@@card_index]["effect"].call(self)
      case ret
      when :previous then @@card_index -= 1
      when :next     then @@card_index += 1
      else
        break
      end
    end
  end
end

#===============================================================================
# Cards of the Pokégear
#===============================================================================
MenuHandlers.add(:pokegear_menu, :clock, {
  "name"   => _INTL("Clock"),
  "order"  => 10,
  "effect" => proc { |_menu|
    scene = PokemonPokegear_Scene.new
    scene.pbStartScene
    ret = scene.pbScene
    scene.pbEndScene
    next ret
  }
})

MenuHandlers.add(:pokegear_menu, :map, {
  "name"   => _INTL("Map"),
  "order"  => 20,
  "effect" => proc { |_menu|
    scene = PokemonRegionMap_Scene.new
    scene.pbStartPokegearScene
    ret = scene.pbPokegearScene
    scene.pbEndScene
    next ret
  }
})

MenuHandlers.add(:pokegear_menu, :phone, {
  "name"   => _INTL("Phone"),
  "order"  => 30,
  "effect" => proc { |_menu|
    scene = PokemonPhone_Scene.new
    screen = PokemonPhoneScreen.new(scene)
    next screen.pbStartScreen
  }
})

MenuHandlers.add(:pokegear_menu, :radio, {
  "name"   => _INTL("Radio"),
  "order"  => 40,
  "effect" => proc { |_menu|
    scene = PokemonRadio_Scene.new
    scene.pbStartScene
    ret = scene.pbScene
    scene.pbEndScene
    next ret
  }
})
