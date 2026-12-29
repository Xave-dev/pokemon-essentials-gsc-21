#===============================================================================
# Pokédex entry. It has the same options as in the original game: turn the page
# of the description, show the area where the species lives, and hear its cry.
#===============================================================================
class PokemonPokedexInfo_Scene
  # The screen is shifted 5 (10) pixels to the left.
  SHIFT         = 0.625
  MENU_POSITION = [1, 6, 11]
  LINES_IN_PAGE = 3

  def pbStartScene(dexlist, index, region)
    @dexlist = dexlist
    @index   = index
    @region  = region
    @brief   = false
    pbCreateSprites
  end

  # For standalone access, when a new species is registered.
  def pbStartSceneBrief(species)
    region = $player.pokedex.unlocked?(-1) ? -1 : 0
    number = pbGetRegionalNumber(region, species)
    @dexlist = [{ :species => species, :number => number, :shift => Settings::DEXES_WITH_OFFSETS.include?(region) }]
    @index   = 0
    @region  = region
    @brief   = true
    pbCreateSprites
  end

  def pbCreateSprites
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @menu_index = 0
    @sprites = {}
    @sprites["background"] = IconSprite.new(0, 0, @viewport)
    @sprites["background"].setBitmap("Graphics/UI/Pokedex/bg_entry")
    @sprites["infosprite"] = PokemonSprite.new(@viewport)
    @sprites["infosprite"].setOffset(PictureOrigin::CENTER)
    @sprites["infosprite"].x = 62
    @sprites["infosprite"].y = 72
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
    pbUpdateDummyPokemon
    drawPage(1)
    pbFadeInAndShow(@sprites) { pbUpdate }
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites) { pbUpdate }
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbUpdateDummyPokemon
    @species = @dexlist[@index][:species]
    @gender, @form, _shiny = $player.pokedex.last_form_seen(@species)
    @sprites["infosprite"].setSpeciesBitmap(@species, @gender, @form, false)
    @pages = nil
  end

  # Splits the species' description into pages.
  def getPages
    text = GameData::Species.get_species_form(@species, @form).pokedex_entry
    overlay = @sprites["overlay"].bitmap
    lines = pbSplitTextIntoLines(overlay, text, 288)
    return lines.each_slice(LINES_IN_PAGE).to_a
  end

  def drawPage(page)
    @page = page
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    species_data = GameData::Species.get_species_form(@species, @form)
    owned = $player.owned?(@species)
    textpos = []
    white = TileDrawing::WHITE
    text = proc { |str, x, y, align = :left| textpos.push([str, x - SHIFT, y, align, white]) }
    text.call(species_data.name, 9, 3)
    text.call((owned) ? species_data.category.upcase : "?????", 9, 5)
    number = @dexlist[@index][:number]
    number -= 1 if @dexlist[@index][:shift]
    text.call((@dexlist[@index][:number] > 0) ? sprintf("%03d", number) : "???", 4, 8)
    text.call(_INTL("HT"), 9, 7)
    text.call(_INTL("WT"), 9, 9)
    height = weight = nil
    if owned
      height = species_data.height
      weight = species_data.weight
    end
    if System.user_language[3..4] == "US"   # If the user is in the United States
      inches = (height / 0.254).round if height
      text.call((height) ? sprintf("%d'%02d\"", inches / 12, inches % 12) : "?'??\"", 19, 7, :right)
      text.call((weight) ? sprintf("%.1flb", weight / 4.5359) : "???lb", 19, 9, :right)
    else
      text.call((height) ? sprintf("%.1fm", height / 10.0) : "?.?m", 19, 7, :right)
      text.call((weight) ? sprintf("%.1fkg", weight / 10.0) : "???kg", 19, 9, :right)
    end
    if owned
      @pages ||= getPages
      (@pages[page - 1] || []).each_with_index { |line, i| text.call(line, 2, 11 + (i * 2)) }
      footprint = GameData::Species.footprint_filename(@species, @form)
      pbDrawImagePositions(overlay, [[footprint, 278, 16]]) if footprint
    end
    overlay.fill_rect(0, 272, overlay.width, 16, Color.new(0, 0, 0, 0))
    # Page number
    pbDrawPageNumber(overlay, page) if page > 1
    # Menu
    if !@brief
      [_INTL("PAGE"), _INTL("AREA"), _INTL("CRY")].each_with_index do |cmd, i|
        text.call(cmd, MENU_POSITION[i] + 1, 17)
      end
      text.call("→", MENU_POSITION[@menu_index], 17)
    end
    pbDrawTileText(overlay, textpos)
  end

  # The background already shows the number of the first page.
  def pbDrawPageNumber(overlay, page)
    overlay.fill_rect(24, 160, 14, 14, TileDrawing::BLACK)
    pbDrawImagePositions(overlay, [["Graphics/UI/Pokedex/page_numbers", 22, 160, (page - 1) * 16, 0, 16, 16]])
  end

  def pbChangeSpecies(direction)
    new_index = @index
    loop do
      new_index += direction
      return if new_index < 0 || new_index >= @dexlist.length
      break if $player.seen?(@dexlist[new_index][:species])
    end
    @index = new_index
    pbUpdateDummyPokemon
    drawPage(1)
    pbSEStop
    Pokemon.play_cry(@species, @form)
  end

  def pbTurnPage
    return false if !@pages || @pages.length <= 1
    drawPage((@page % @pages.length) + 1)
    return true
  end

  def pbScene
    Pokemon.play_cry(@species, @form)
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        case @menu_index
        when 0   # Page
          pbPlayDecisionSE if pbTurnPage
        when 1   # Area
          pbPlayDecisionSE
          pbShowArea
        when 2   # Cry
          pbSEStop
          Pokemon.play_cry(@species, @form)
        end
      elsif Input.trigger?(Input::LEFT)
        @menu_index = (@menu_index - 1) % MENU_POSITION.length
        pbPlayCursorSE
        drawPage(@page)
      elsif Input.trigger?(Input::RIGHT)
        @menu_index = (@menu_index + 1) % MENU_POSITION.length
        pbPlayCursorSE
        drawPage(@page)
      elsif Input.trigger?(Input::UP)
        pbChangeSpecies(-1)
      elsif Input.trigger?(Input::DOWN)
        pbChangeSpecies(1)
      end
    end
    return @index
  end

  def pbSceneBrief
    Pokemon.play_cry(@species, @form)
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if Input.trigger?(Input::BACK) || Input.trigger?(Input::USE)
        next if Input.trigger?(Input::USE) && @pages && @page < @pages.length && pbTurnPage
        pbPlayCloseMenuSE
        break
      end
    end
  end

  # Shows the places on the Town Map where the species can be found.
  def pbShowArea
    region = @region
    region = pbGetCurrentRegion(0) if region < 0 || !GameData::TownMap.exists?(region)
    pbFadeOutIn do
      scene = PokemonRegionMap_Scene.new(region)
      scene.pbStartAreaScene(@species)
      scene.pbAreaScene
      scene.pbEndScene
    end
  end
end

#===============================================================================
#
#===============================================================================
class PokemonPokedexInfoScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen(dexlist, index, region)
    @scene.pbStartScene(dexlist, index, region)
    ret = @scene.pbScene
    @scene.pbEndScene
    return ret   # Index of last species viewed in dexlist
  end

  # For use from a Pokémon's summary screen.
  def pbStartSceneSingle(species)
    region = -1
    if Settings::USE_CURRENT_REGION_DEX
      region = pbGetCurrentRegion
      region = -1 if region >= $player.pokedex.dexes_count - 1
    else
      region = $PokemonGlobal.pokedexDex   # National Dex -1, regional Dexes 0, 1, etc.
    end
    dexnum = pbGetRegionalNumber(region, species)
    dexnumshift = Settings::DEXES_WITH_OFFSETS.include?(region)
    dexlist = [{
      :species => species,
      :name    => GameData::Species.get(species).name,
      :number  => dexnum,
      :shift   => dexnumshift
    }]
    @scene.pbStartScene(dexlist, 0, region)
    @scene.pbScene
    @scene.pbEndScene
  end

  # For use when capturing or otherwise obtaining a new species.
  def pbDexEntry(species)
    @scene.pbStartSceneBrief(species)
    @scene.pbSceneBrief
    @scene.pbEndScene
  end
end
