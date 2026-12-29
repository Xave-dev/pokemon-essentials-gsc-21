#===============================================================================
# List of species. Each one takes up two rows of tiles: its number and its name.
#===============================================================================
class Window_Pokedex < Window_DrawableCommand
  VISIBLE_ENTRIES = 7

  def initialize(x, y, viewport)
    @commands = []
    super(x, y, 188, (VISIBLE_ENTRIES * 32) + 48, viewport)
    self.windowskin = nil
    @icon_own = AnimatedBitmap.new("Graphics/UI/Pokedex/icon_own")
    pbSetSystemFont(self.contents)
  end

  def dispose
    @icon_own&.dispose
    super
  end

  def commands=(value)
    @commands = value
    @item_max = value.length
    self.index = 0 if self.index >= value.length
    refresh
  end

  def species
    return (@commands.length == 0) ? 0 : @commands[self.index][:species]
  end

  def itemCount
    return @commands.length
  end

  def page_item_max
    return VISIBLE_ENTRIES
  end

  def refresh
    return if !@icon_own
    @item_max = itemCount
    self.contents = pbDoEnsureBitmap(self.contents, self.width, self.height)
    self.contents.clear
    self.ox = 0
    self.oy = 0
    textpos = []
    VISIBLE_ENTRIES.times do |i|
      entry = @commands[self.top_item + i]
      break if !entry
      number = entry[:number]
      number -= 1 if entry[:shift]
      textpos.push([sprintf("%03d", number), 0, (i * 2) + 1, :left, TileDrawing::WHITE])
      name = ($player.seen?(entry[:species])) ? entry[:name] : "-----"
      textpos.push([pbCropText(self.contents, name, 164), 1, (i * 2) + 2, :left, TileDrawing::WHITE])
      pbCopyBitmap(self.contents, @icon_own.bitmap, 0, (i * 32) + 32) if $player.owned?(entry[:species])
    end
    pbDrawTileText(self.contents, textpos)
  end

  def update
    old_index = self.index
    super
    @uparrow.visible   = false
    @downarrow.visible = false
    refresh if self.index != old_index
  end
end

#===============================================================================
# Pokédex main screen
#===============================================================================
class PokemonPokedex_Scene
  MODENUMERICAL = 0
  MODEATOZ      = 1

  # Position of the list of species.
  LIST_X = 134

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
    cursor = @sprites["cursor"]
    return if !cursor || !@sprites["pokedex"]
    row = @sprites["pokedex"].index - @sprites["pokedex"].top_item
    cursor.src_rect.y = (row == 0) ? 64 : 0
    cursor.y          = row * 32
  end

  def pbStartScene
    @sprites = {}
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites["background"] = IconSprite.new(0, 0, @viewport)
    @sprites["background"].setBitmap("Graphics/UI/Pokedex/bg_list")
    @sprites["icon"] = PokemonSprite.new(@viewport)
    @sprites["icon"].setOffset(PictureOrigin::CENTER)
    @sprites["icon"].x = 62
    @sprites["icon"].y = 72
    @sprites["unseen"] = IconSprite.new(6, 16, @viewport)
    @sprites["unseen"].setBitmap("Graphics/UI/Pokedex/unseen")
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
    @sprites["pokedex"] = Window_Pokedex.new(LIST_X - 16, -16, @viewport)
    @sprites["cursor"] = IconSprite.new(LIST_X - 8, 0, @viewport)
    @sprites["cursor"].setBitmap("Graphics/UI/Pokedex/cursor")
    @sprites["cursor"].src_rect.height = 64
    @sprites["cursor"].z = @sprites["pokedex"].z + 1
    @searchResults = false
    @searchParams  = [-1, -1]
    pbRefreshDexList($PokemonGlobal.pokedexIndex[pbGetSavePositionIndex])
    pbDeactivateWindows(@sprites)
    pbUpdate
    pbFadeInAndShow(@sprites)
    pbRefresh
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites)
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  # Gets the region used for displaying Pokédex entries. Species will be listed
  # according to the given region's numbering and the returned region can have
  # any value defined in the town map data file. It is currently set to the
  # return value of pbGetCurrentRegion, and thus will change according to the
  # current map's MapPosition metadata setting.
  def pbGetPokedexRegion
    if Settings::USE_CURRENT_REGION_DEX
      region = pbGetCurrentRegion
      region = -1 if region >= $player.pokedex.dexes_count - 1
      return region
    else
      return $PokemonGlobal.pokedexDex   # National Dex -1, regional Dexes 0, 1, etc.
    end
  end

  # Determines which index of the array $PokemonGlobal.pokedexIndex to save the
  # "last viewed species" in. All regional dexes come first in order, then the
  # National Dex at the end.
  def pbGetSavePositionIndex
    index = pbGetPokedexRegion
    if index == -1   # National Dex (comes after regional Dex indices)
      index = $player.pokedex.dexes_count - 1
    end
    return index
  end

  def pbCanAddForModeList?(mode, species)
    return $player.seen?(species) if mode == MODEATOZ
    return true   # For MODENUMERICAL
  end

  def pbGetDexList
    region = pbGetPokedexRegion
    regionalSpecies = pbAllRegionalSpecies(region)
    if !regionalSpecies || regionalSpecies.length == 0
      # If no Regional Dex defined for the given region, use the National Pokédex
      regionalSpecies = []
      GameData::Species.each_species { |s| regionalSpecies.push(s.id) }
    end
    shift = Settings::DEXES_WITH_OFFSETS.include?(region)
    ret = []
    regionalSpecies.each_with_index do |species, i|
      next if !species
      next if !pbCanAddForModeList?($PokemonGlobal.pokedexMode, species)
      _gender, form, _shiny = $player.pokedex.last_form_seen(species)
      species_data = GameData::Species.get_species_form(species, form)
      ret.push({
        :species => species,
        :name    => species_data.name,
        :number  => i + 1,
        :shift   => shift,
        :types   => species_data.types
      })
    end
    return ret
  end

  def pbRefreshDexList(index = 0)
    dexlist = pbGetDexList
    case $PokemonGlobal.pokedexMode
    when MODEATOZ
      dexlist.sort! { |a, b| (a[:name] == b[:name]) ? a[:number] <=> b[:number] : a[:name] <=> b[:name] }
    else
      # Hide the Dex number 0 species if unseen
      dexlist[0] = nil if dexlist[0] && dexlist[0][:shift] && !$player.seen?(dexlist[0][:species])
      # Remove unseen species from the end of the list
      i = dexlist.length - 1
      loop do
        break if i < 0 || !dexlist[i] || $player.seen?(dexlist[i][:species])
        dexlist[i] = nil
        i -= 1
      end
      dexlist.compact!
      # Sort species in ascending order by Regional Dex number
      dexlist.sort! { |a, b| a[:number] <=> b[:number] }
    end
    pbSetDexList(dexlist, index)
  end

  def pbSetDexList(dexlist, index)
    @dexlist = dexlist
    @sprites["pokedex"].commands = @dexlist
    @sprites["pokedex"].index    = index
    @sprites["pokedex"].refresh
    pbRefresh
  end

  def pbRefresh
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    region = pbGetPokedexRegion
    pbDrawTileText(overlay, [
      [_INTL("SEEN"), 0.375, 11, :left, TileDrawing::WHITE],
      [$player.pokedex.seen_count(region).to_s, 7.375, 12, :right, TileDrawing::WHITE],
      [_INTL("OWN"), 0.375, 14, :left, TileDrawing::WHITE],
      [$player.pokedex.owned_count(region).to_s, 7.375, 15, :right, TileDrawing::WHITE]
    ])
    species = @sprites["pokedex"].species
    seen = species != 0 && $player.seen?(species)
    setIconBitmap((seen) ? species : nil)
    @sprites["icon"].visible   = seen
    @sprites["unseen"].visible = !seen
  end

  def setIconBitmap(species)
    return if !species
    gender, form, _shiny = $player.pokedex.last_form_seen(species)
    @sprites["icon"].setSpeciesBitmap(species, gender, form, false)
  end

  #-----------------------------------------------------------------------------

  # Creates the sprites of the Option and Search screens.
  def pbOpenSubscreen(background)
    pbFadeOutIn do
      @subscreen = {}
      @subscreen["bg"] = IconSprite.new(0, 0, @viewport)
      @subscreen["bg"].setBitmap(background)
      @subscreen["bg"].z = 1000
      @subscreen["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
      @subscreen["overlay"].z = 1001
      pbSetSystemFont(@subscreen["overlay"].bitmap)
      yield
    end
  end

  def pbCloseSubscreen
    pbFadeOutIn do
      yield if block_given?
      pbDisposeSpriteHash(@subscreen)
    end
  end

  # Draws the texts of a subscreen. Those are written in white.
  def pbDrawSubscreen(textpos, cursor)
    @subscreen["overlay"].bitmap.clear
    textpos.push(["→", cursor[0], cursor[1]])
    textpos.each { |t| t[3] ||= :left }
    textpos.each { |t| t[4] = TileDrawing::WHITE }
    pbDrawTileText(@subscreen["overlay"].bitmap, textpos)
  end

  # Choose the order in which species are listed.
  def pbDexOptions
    commands = [_INTL("NUMERICAL MODE"), _INTL("A to Z MODE")]
    help = [[_INTL("κΜ are listed by"), _INTL("number.")],
            [_INTL("κΜ are listed"), _INTL("alphabetically.")]]
    index = ($PokemonGlobal.pokedexMode == MODEATOZ) ? 1 : 0
    draw = proc {
      textpos = [[_INTL("OPTION"), 2, 1], [help[index][0], 1, 14], [help[index][1], 1, 16]]
      commands.each_with_index { |cmd, i| textpos.push([cmd, 3, 4 + (i * 2)]) }
      pbDrawSubscreen(textpos, [2, 4 + (index * 2)])
    }
    pbOpenSubscreen("Graphics/UI/Pokedex/bg_options") { draw.call }
    loop do
      Graphics.update
      Input.update
      if Input.trigger?(Input::UP) || Input.trigger?(Input::DOWN)
        pbPlayCursorSE
        index = 1 - index
        draw.call
      elsif Input.trigger?(Input::BACK)
        pbPlayCancelSE
        pbCloseSubscreen
        break
      elsif Input.trigger?(Input::USE)
        pbPlayDecisionSE
        pbCloseSubscreen do
          $PokemonGlobal.pokedexMode = index
          $PokemonGlobal.pokedexIndex[pbGetSavePositionIndex] = 0
          @searchResults = false
          pbRefreshDexList
        end
        break
      end
    end
    Input.update
  end

  # Search for species by type.
  def pbDexSearch
    types = [nil]
    GameData::Type.each { |type| types.push(type) if !type.pseudo_type }
    sel = @searchParams.map { |type| [types.index { |t| t && t.id == type } || 0, 0].max }
    sel[0] = 1 if sel[0] == 0
    index = 0
    rows = [4, 6, 13, 15]
    draw = proc {
      textpos = [[_INTL("SEARCH"), 2, 1], [_INTL("TYPE1"), 3, 4], [_INTL("TYPE2"), 3, 6],
                 [_INTL("BEGIN SEARCH!!"), 3, 13], [_INTL("CANCEL"), 3, 15]]
      2.times { |i| textpos.push([(sel[i] == 0) ? "----" : types[sel[i]].name.upcase, 13, rows[i], :center]) }
      pbDrawSubscreen(textpos, [2, rows[index]])
    }
    pbOpenSubscreen("Graphics/UI/Pokedex/bg_search") { draw.call }
    loop do
      Graphics.update
      Input.update
      if Input.trigger?(Input::UP)
        pbPlayCursorSE
        index = (index + 3) % 4
        draw.call
      elsif Input.trigger?(Input::DOWN)
        pbPlayCursorSE
        index = (index + 1) % 4
        draw.call
      elsif index < 2 && (Input.repeat?(Input::LEFT) || Input.repeat?(Input::RIGHT) || Input.trigger?(Input::USE))
        pbPlayCursorSE
        sel[index] = (sel[index] + ((Input.repeat?(Input::LEFT)) ? -1 : 1)) % types.length
        sel[0] = (Input.repeat?(Input::LEFT)) ? types.length - 1 : 1 if sel[0] == 0
        draw.call
      elsif Input.trigger?(Input::BACK) || (index == 3 && Input.trigger?(Input::USE))
        pbPlayCancelSE
        pbCloseSubscreen
        break
      elsif Input.trigger?(Input::USE)
        params = sel.map { |i| types[i]&.id }
        dexlist = pbSearchDexList(params)
        if dexlist.empty?
          pbPlayBuzzerSE
          pbMessage(_INTL("The specified type was not found."))
        else
          pbPlayDecisionSE
          pbCloseSubscreen do
            @searchResults = true
            @searchParams  = params
            pbSetDexList(dexlist, 0)
          end
          break
        end
      end
    end
    Input.update
  end

  def pbSearchDexList(params)
    return pbGetDexList.find_all do |item|
      next false if !$player.owned?(item[:species])
      next params.compact.all? { |type| item[:types].include?(type) }
    end
  end

  def pbCloseSearch
    @searchResults = false
    pbRefreshDexList($PokemonGlobal.pokedexIndex[pbGetSavePositionIndex])
  end

  #-----------------------------------------------------------------------------

  def pbDexEntry(index)
    ret = index
    pbFadeOutIn do
      scene = PokemonPokedexInfo_Scene.new
      screen = PokemonPokedexInfoScreen.new(scene)
      ret = screen.pbStartScreen(@dexlist, index, pbGetPokedexRegion)
      $PokemonGlobal.pokedexIndex[pbGetSavePositionIndex] = ret if !@searchResults
      @sprites["pokedex"].index = ret
      @sprites["pokedex"].refresh
      pbRefresh
    end
  end

  def pbPokedex
    pbActivateWindow(@sprites, "pokedex") do
      loop do
        Graphics.update
        Input.update
        oldindex = @sprites["pokedex"].index
        pbUpdate
        if oldindex != @sprites["pokedex"].index
          $PokemonGlobal.pokedexIndex[pbGetSavePositionIndex] = @sprites["pokedex"].index if !@searchResults
          pbRefresh
        end
        if Input.trigger?(Input::ACTION) || Input.trigger?(Input::SPECIAL)
          pbSEPlay("GUI pokedex open")
          @sprites["pokedex"].active = false
          (Input.trigger?(Input::ACTION)) ? pbDexSearch : pbDexOptions
          @sprites["pokedex"].active = true
        elsif Input.trigger?(Input::BACK)
          pbPlayCloseMenuSE
          break if !@searchResults
          pbCloseSearch
        elsif Input.trigger?(Input::USE)
          if $player.seen?(@sprites["pokedex"].species)
            pbSEPlay("GUI pokedex open")
            pbDexEntry(@sprites["pokedex"].index)
          end
        end
      end
    end
  end
end

#===============================================================================
#
#===============================================================================
class PokemonPokedexScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen
    @scene.pbStartScene
    @scene.pbPokedex
    @scene.pbEndScene
  end
end
