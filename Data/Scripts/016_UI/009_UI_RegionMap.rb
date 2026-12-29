#===============================================================================
# Town Map. It is shown in the Pokégear, when looking at a map, when choosing
# where to fly to and when looking at the area of a species in the Pokédex.
#===============================================================================
class PokemonRegionMap_Scene
  include PokegearCard

  # Size of the map in squares, and size of a square in pixels.
  LEFT          = 0
  TOP           = 0
  RIGHT         = 17
  BOTTOM        = 14
  SQUARE_WIDTH  = 16
  SQUARE_HEIGHT = 16
  # Position of the map on the screen.
  MAP_X         = 16
  MAP_Y         = 48

  def initialize(region = -1, wallmap = true)
    @region  = region
    @wallmap = wallmap
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbCreateSprites(background = "Town Map/bg")
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    playerpos = $game_map.metadata&.town_map_position
    @region = (playerpos) ? playerpos[0] : 0 if @region < 0 || !GameData::TownMap.exists?(@region)
    @map = GameData::TownMap.get(@region)
    if background == :pokegear
      pbAddPokegearBackground("map")
    else
      filename = "Graphics/UI/" + background
      filename += "_f" if $player.female?
      @sprites["background"] = IconSprite.new(0, 0, @viewport)
      @sprites["background"].setBitmap(filename)
      @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
      @sprites["overlay"].z = 50
      pbSetSystemFont(@sprites["overlay"].bitmap)
    end
    filename = "Graphics/UI/Town Map/#{@map.filename}"
    filename += "_f" if $player.female? && pbResolveBitmap(filename + "_f")
    @sprites["map"] = IconSprite.new(MAP_X, MAP_Y, @viewport)
    @sprites["map"].setBitmap(filename)
    # Player
    @player_position = (playerpos && playerpos[0] == @region) ? playerpos[1, 2] : nil
    if @player_position
      charset = pbGetPlayerCharset(GameData::PlayerMetadata.get($player.character_ID).walk_charset, nil, true)
      @sprites["player"] = TrainerWalkingCharSprite.new(charset, @viewport)
      set_sprite_position(@sprites["player"], @player_position[0], @player_position[1])
      @sprites["player"].z = 10
    end
    @points = []
    @index  = 0
  end

  # Icons are 2x2 squares in size, and are centered on a square.
  def set_sprite_position(sprite, x, y)
    sprite.x = MAP_X + (x * SQUARE_WIDTH) - (SQUARE_WIDTH / 2)
    sprite.y = MAP_Y + (y * SQUARE_HEIGHT) - (SQUARE_HEIGHT / 2)
  end

  def add_cursor
    @sprites["cursor"] = IconSprite.new(0, 0, @viewport)
    @sprites["cursor"].setBitmap("Graphics/UI/Town Map/cursor")
    @sprites["cursor"].z = 20
    @index = @points.index { |point| point[0, 2] == @player_position } || 0
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites) if @faded_in
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def point_shown?(point)
    return true if !point[7]
    return !@wallmap && point[7] > 0 && $game_switches[point[7]]
  end

  def point_name(point)
    return pbGetMessageFromHash(MessageTypes::REGION_LOCATION_NAMES, point[2])
  end

  def pbGetHealingSpot(point)
    return nil if !point[4] || !point[5] || !point[6]
    return point[4, 3]
  end

  # Writes the name of the selected place.
  def pbDrawPlaceName(tile_x, max_width)
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    point = @points[@index]
    return if !point
    lines = pbSplitTextIntoLines(overlay, point_name(point), max_width)
    pbDrawTileText(overlay, lines[0, 2].each_with_index.map { |line, i| [line, tile_x, i] })
    pbDrawImagePositions(overlay, [["Graphics/UI/Town Map/arrows", (tile_x - 1) * 16, 0]])
    set_sprite_position(@sprites["cursor"], point[0], point[1]) if @sprites["cursor"]
  end

  # Selects the previous/next place on the map.
  def pbChangePlace
    return false if @points.length <= 1
    if Input.repeat?(Input::UP)
      @index = (@index + 1) % @points.length
    elsif Input.repeat?(Input::DOWN)
      @index = (@index - 1) % @points.length
    else
      return false
    end
    pbPlayCursorSE
    return true
  end

  #-----------------------------------------------------------------------------
  # Map card of the Pokégear
  #-----------------------------------------------------------------------------

  def pbStartPokegearScene
    @wallmap = false
    pbCreateSprites(:pokegear)
    @points = @map.point.find_all { |point| point_shown?(point) }
    add_cursor
    pbDrawPlaceName(9, 176)
  end

  def pbPokegearScene
    loop do
      Graphics.update
      Input.update
      pbUpdate
      pbDrawPlaceName(9, 176) if pbChangePlace
      leaving, ret = pbPokegearInput
      return ret if leaving
    end
  end

  #-----------------------------------------------------------------------------
  # Looking at a map, and choosing where to fly to
  #-----------------------------------------------------------------------------

  def pbStartScene(_as_editor = false, fly_map = false)
    @fly_map = fly_map
    pbCreateSprites
    @points = @map.point.find_all { |point| point_shown?(point) }
    if @fly_map
      @points.delete_if do |point|
        spot = pbGetHealingSpot(point)
        next !spot || !($PokemonGlobal.visitedMaps[spot[0]] || ($DEBUG && Input.press?(Input::CTRL)))
      end
    end
    add_cursor
    pbDrawPlaceName(2, 272)
    @faded_in = true
    pbFadeInAndShow(@sprites) { pbUpdate }
  end

  def pbMapScene
    loop do
      Graphics.update
      Input.update
      pbUpdate
      pbDrawPlaceName(2, 272) if pbChangePlace
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        return nil
      elsif Input.trigger?(Input::USE)
        if !@fly_map
          pbPlayCloseMenuSE
          return nil
        elsif @points[@index]
          pbPlayDecisionSE
          return pbGetHealingSpot(@points[@index])
        end
      end
    end
  end

  #-----------------------------------------------------------------------------
  # Area of a species
  #-----------------------------------------------------------------------------

  def pbStartAreaScene(species)
    @species = species
    @first_region = @region
    pbCreateAreaSprites
  end

  def pbCreateAreaSprites
    pbCreateSprites
    @sprites["player"].visible = false if @sprites["player"]
    pbDrawTileText(@sprites["overlay"].bitmap, [
      [_INTL("{1}'S NEST", GameData::Species.get(@species).name.upcase), 2, 0]
    ])
    pbGetNestPoints.each_with_index do |point, i|
      @sprites["nest#{i}"] = IconSprite.new(MAP_X + (point[0] * SQUARE_WIDTH), MAP_Y + (point[1] * SQUARE_HEIGHT), @viewport)
      @sprites["nest#{i}"].setBitmap("Graphics/UI/Town Map/icon_nest")
      @sprites["nest#{i}"].z = 10
    end
  end

  def pbGetNestPoints
    ret = []
    GameData::Encounter.each_of_version($PokemonGlobal.encounter_version) do |enc_data|
      found = enc_data.types.any? do |_type, slots|
        next slots&.any? { |slot| GameData::Species.get(slot[1]).species == @species }
      end
      next if !found
      map_metadata = GameData::MapMetadata.try_get(enc_data.map)
      next if !map_metadata || map_metadata.has_flag?("HideEncountersInPokedex")
      position = map_metadata.town_map_position
      ret.push(position[1, 2]) if position && position[0] == @region
    end
    return ret.uniq
  end

  def pbAreaScene
    regions = GameData::TownMap.keys.sort
    loop do
      Graphics.update
      Input.update
      pbUpdate
      visible = (System.uptime * 2).to_i.even?
      @sprites.each { |key, sprite| sprite.visible = visible if key[/^nest/] }
      if Input.trigger?(Input::BACK) || Input.trigger?(Input::USE)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::LEFT) || Input.trigger?(Input::RIGHT)
        new_region = regions[regions.index(@region) + ((Input.trigger?(Input::LEFT)) ? -1 : 1)]
        new_region = nil if Input.trigger?(Input::LEFT) && regions.index(@region) == 0
        next if !new_region
        pbDisposeSpriteHash(@sprites)
        @viewport.dispose
        @region = new_region
        pbCreateAreaSprites
      end
    end
  end
end

#===============================================================================
#
#===============================================================================
class PokemonRegionMapScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartFlyScreen
    @scene.pbStartScene(false, true)
    ret = @scene.pbMapScene
    @scene.pbEndScene
    return ret
  end

  def pbStartScreen
    @scene.pbStartScene
    @scene.pbMapScene
    @scene.pbEndScene
    return nil
  end
end

#===============================================================================
#
#===============================================================================
def pbShowMap(region = -1, wallmap = true)
  pbFadeOutIn do
    scene = PokemonRegionMap_Scene.new(region, wallmap)
    screen = PokemonRegionMapScreen.new(scene)
    screen.pbStartScreen
  end
end
