#===============================================================================
# Pokédex Regional Dexes list menu screen
# * For choosing which region list to view. Only appears when there is more
#   than one accessible region list to choose from, and if
#   Settings::USE_CURRENT_REGION_DEX is false.
#===============================================================================
class PokemonPokedexMenu_Scene
  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  # commands2 contains arrays with the seen and owned counts of each Dex.
  def pbStartScene(commands, commands2)
    @commands  = commands
    @commands2 = commands2
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    addBackgroundOrColoredPlane(@sprites, "background", "bg", TileDrawing::WHITE, @viewport)
    @sprites["commands"] = Window_CommandPokemon.newWithSize(commands, 0, 0, Graphics.width, 192, @viewport)
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, 96, @viewport)
    @sprites["overlay"].y = 192
    pbSetSystemFont(@sprites["overlay"].bitmap)
    pbRefresh
    pbFadeInAndShow(@sprites) { pbUpdate }
  end

  def pbRefresh
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    pbDrawTileFrame(overlay, 0, 0, 20, 6)
    counts = @commands2[@sprites["commands"].index]
    return if !counts
    pbDrawTileText(overlay, [
      [_INTL("SEEN"), 1, 2], [counts[0].to_s, 18, 2, :right],
      [_INTL("OWN"), 1, 4], [counts[1].to_s, 18, 4, :right]
    ])
  end

  def pbScene
    ret = -1
    loop do
      Graphics.update
      Input.update
      old_index = @sprites["commands"].index
      pbUpdate
      pbRefresh if @sprites["commands"].index != old_index
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        ret = @sprites["commands"].index
        (ret == @commands.length - 1) ? pbPlayCloseMenuSE : pbSEPlay("GUI pokedex open")
        break
      end
    end
    return ret
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites) { pbUpdate }
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end
end

#===============================================================================
#
#===============================================================================
class PokemonPokedexMenuScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen
    commands  = []
    commands2 = []
    dexnames = Settings.pokedex_names
    $player.pokedex.accessible_dexes.each do |dex|
      if dexnames[dex].nil?
        commands.push(_INTL("Pokédex"))
      elsif dexnames[dex].is_a?(Array)
        commands.push(dexnames[dex][0])
      else
        commands.push(dexnames[dex])
      end
      commands2.push([$player.pokedex.seen_count(dex),
                      $player.pokedex.owned_count(dex),
                      pbGetRegionalDexLength(dex)])
    end
    commands.push(_INTL("Exit"))
    @scene.pbStartScene(commands, commands2)
    loop do
      cmd = @scene.pbScene
      break if cmd < 0 || cmd >= commands2.length   # Cancel/Exit
      $PokemonGlobal.pokedexDex = $player.pokedex.accessible_dexes[cmd]
      pbFadeOutIn do
        scene = PokemonPokedex_Scene.new
        screen = PokemonPokedexScreen.new(scene)
        screen.pbStartScreen
      end
    end
    @scene.pbEndScene
  end
end
