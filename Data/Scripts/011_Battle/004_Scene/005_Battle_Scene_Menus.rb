#===============================================================================
# Base class for all three menu classes below
#===============================================================================
class Battle::Scene::MenuBase
  attr_accessor :x
  attr_accessor :y
  attr_reader   :z
  attr_reader   :visible
  attr_reader   :color
  attr_reader   :index
  attr_reader   :mode

  def initialize(viewport = nil)
    @x          = 0
    @y          = 0
    @z          = 0
    @visible    = false
    @color      = Color.new(0, 0, 0, 0)
    @index      = 0
    @mode       = 0
    @disposed   = false
    @sprites    = {}
    @visibility = {}
  end

  def dispose
    return if disposed?
    pbDisposeSpriteHash(@sprites)
    @disposed = true
  end

  def disposed?; return @disposed; end

  def z=(value)
    @z = value
    @sprites.each do |i|
      i[1].z = value if !i[1].disposed?
    end
  end

  def visible=(value)
    @visible = value
    @sprites.each do |i|
      i[1].visible = (value && @visibility[i[0]]) if !i[1].disposed?
    end
  end

  def color=(value)
    @color = value
    @sprites.each do |i|
      i[1].color = value if !i[1].disposed?
    end
  end

  def index=(value)
    oldValue = @index
    @index = value
    refresh if @index != oldValue
  end

  def mode=(value)
    oldValue = @mode
    @mode = value
    refresh if @mode != oldValue
  end

  def addSprite(key, sprite)
    @sprites[key]    = sprite
    @visibility[key] = true
  end

  def setIndexAndMode(index, mode)
    oldIndex = @index
    oldMode  = @mode
    @index = index
    @mode  = mode
    refresh if @index != oldIndex || @mode != oldMode
  end

  def refresh; end

  def update
    pbUpdateSpriteHash(@sprites)
  end
end

#===============================================================================
# Command menu (Fight/Pokémon/Pack/Run)
#===============================================================================
class Battle::Scene::CommandMenu < Battle::Scene::MenuBase
  # Tile coordinates of each command, relative to this menu.
  COMMAND_POSITIONS = [[10, 2], [16, 2], [10, 4], [16, 4]]

  def initialize(viewport, z)
    super(viewport)
    self.y = Graphics.height - 96
    @commands = []
    @overlay = BitmapSprite.new(Graphics.width, 96, viewport)
    @overlay.y = self.y
    pbSetSystemFont(@overlay.bitmap)
    addSprite("overlay", @overlay)
    self.z = z
    refresh
  end

  # value is an array: [message, command 0, command 1, command 2, command 3]
  def setTexts(value)
    @commands = value[1, 4]
    refresh
  end

  def refresh
    bitmap = @overlay.bitmap
    bitmap.clear
    pbDrawTileFrame(bitmap, 0, 0, 20, 6)
    pbDrawTileFrame(bitmap, 8, 0, 12, 6)
    textpos = []
    @commands.each_with_index do |command, i|
      tile_x, tile_y = COMMAND_POSITIONS[i]
      textpos.push(["→", tile_x - 1, tile_y]) if i == @index
      textpos.push([command, tile_x, tile_y])
    end
    pbDrawTileText(bitmap, textpos)
  end
end

#===============================================================================
# Fight menu (choose a move)
#===============================================================================
class Battle::Scene::FightMenu < Battle::Scene::MenuBase
  attr_reader :battler
  attr_reader :shiftMode

  # NOTE: @mode is for the display of Mega Evolution.
  #       0=don't show, 1=show unpressed, 2=show pressed
  def initialize(viewport, z)
    super(viewport)
    self.y = Graphics.height - 160
    @battler   = nil
    @shiftMode = 0
    @overlay = BitmapSprite.new(Graphics.width, 160, viewport)
    @overlay.y = self.y
    pbSetSystemFont(@overlay.bitmap)
    addSprite("overlay", @overlay)
    self.z = z
  end

  def battler=(value)
    @battler = value
    refresh
  end

  def shiftMode=(value)
    return if @shiftMode == value
    @shiftMode = value
    refresh
  end

  def refresh
    return if !@battler
    bitmap = @overlay.bitmap
    bitmap.clear
    pbDrawTileFrame(bitmap, 0, 4, 20, 6)
    pbDrawTileFrame(bitmap, 4, 4, 16, 6)
    pbDrawTileFrame(bitmap, 0, 0, 11, 5)
    draw_moves
    draw_selected_move_info
    draw_special_options
  end

  def draw_moves
    textpos = []
    Pokemon::MAX_MOVES.times do |i|
      move = @battler.moves[i]
      textpos.push(["→", 5, 5 + i]) if i == @index
      textpos.push([(move) ? pbCropText(@overlay.bitmap, move.name, 200) : "-", 6, 5 + i])
    end
    pbDrawTileText(@overlay.bitmap, textpos)
  end

  def draw_selected_move_info
    move = @battler.moves[@index]
    return if !move
    textpos = [
      [_INTL("TYPE/"), 1, 1],
      [GameData::Type.get(move.display_type(@battler)).name.upcase, 2, 2]
    ]
    textpos.push(["#{move.pp}/#{move.total_pp}", 10, 3, :right]) if move.total_pp > 0
    pbDrawTileText(@overlay.bitmap, textpos)
  end

  # Whether Mega Evolution (Action key) and shifting (Special key) are possible.
  def draw_special_options
    textpos = []
    if @mode > 0
      textpos.push([_INTL("MEGA"), 0.5, 6, :left, (@mode == 2) ? TileDrawing::RED : TileDrawing::BLACK])
    end
    textpos.push([_INTL("SHFT"), 0.5, 8]) if @shiftMode > 0
    return if textpos.empty?
    pbSetNarrowFont(@overlay.bitmap)
    pbDrawTileText(@overlay.bitmap, textpos)
    pbSetSystemFont(@overlay.bitmap)
  end
end

#===============================================================================
# Target menu (choose a move's target)
#===============================================================================
class Battle::Scene::TargetMenu < Battle::Scene::MenuBase
  attr_accessor :mode

  def initialize(viewport, z, sideSizes)
    super(viewport)
    @sideSizes = sideSizes
    self.y = Graphics.height - 96
    @texts = []
    # NOTE: @mode is for which targets are shown as selected.
    #       0=select 1 target (@index), 1=select all targets with text
    @overlay = BitmapSprite.new(Graphics.width, 96, viewport)
    @overlay.y = self.y
    pbSetNarrowFont(@overlay.bitmap)
    addSprite("overlay", @overlay)
    self.z = z
    refresh
  end

  def setDetails(texts, mode)
    @texts = texts
    @mode  = mode
    refresh
  end

  def refresh
    bitmap = @overlay.bitmap
    bitmap.clear
    pbDrawTileFrame(bitmap, 0, 0, 20, 6)
    textpos = []
    cursorpos = []
    @texts.each_with_index do |text, i|
      next if !text
      # NOTE: Battler indices go from left to right from the perspective of that
      #       side's trainer, so foes are listed the other way round.
      side_size = @sideSizes[i % 2]
      column = (i.even?) ? i / 2 : side_size - 1 - (i / 2)
      width = 18.0 / side_size
      tile_x = 1 + (column * width)
      tile_y = (i.even?) ? 4 : 2
      cursorpos.push(["→", tile_x, tile_y]) if @mode == 1 || i == @index
      textpos.push([pbCropText(bitmap, text, ((width - 1) * 16).floor), tile_x + 1, tile_y])
    end
    pbDrawTileText(bitmap, textpos)
    # The narrow font doesn't have the cursor
    pbSetSystemFont(bitmap)
    pbDrawTileText(bitmap, cursorpos)
    pbSetNarrowFont(bitmap)
  end
end
