#===============================================================================
# Pokémon summary screen
# Its pages are:
#   1 = status, type(s) and Exp. (pink)
#   2 = held item and moves (green)
#   3 = Original Trainer and stats (blue)
#===============================================================================
class PokemonSummary_Scene
  PAGE_COUNT = 3

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def create_common_sprites(party, partyindex)
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @party      = party
    @partyindex = partyindex
    @pokemon    = @party[@partyindex]
    @sprites = {}
    @sprites["background"] = IconSprite.new(0, 0, @viewport)
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    @sprites["overlay"].z = 1
    pbSetSystemFont(@sprites["overlay"].bitmap)
    @sprites["pokeicon"] = PokemonIconSprite.new(@pokemon, @viewport)
    @sprites["pokeicon"].setOffset(PictureOrigin::TOP_LEFT)
    @sprites["pokeicon"].x       = 16
    @sprites["pokeicon"].y       = 4
    @sprites["pokeicon"].z       = 2
    @sprites["pokeicon"].visible = false
    @sprites["messagebox"] = Window_AdvancedTextPokemon.new("")
    @sprites["messagebox"].z              = 10
    @sprites["messagebox"].viewport       = @viewport
    @sprites["messagebox"].visible        = false
    @sprites["messagebox"].letterbyletter = true
    pbBottomLeftLines(@sprites["messagebox"], 2)
  end

  def pbStartScene(party, partyindex, inbattle = false)
    create_common_sprites(party, partyindex)
    @inbattle = inbattle
    @page     = 1
    @sprites["pokemon"] = PokemonSprite.new(@viewport)
    @sprites["pokemon"].setOffset(PictureOrigin::BOTTOM)
    @sprites["pokemon"].x = 56
    @sprites["pokemon"].y = 112
    @sprites["pokemon"].z = 2
    @sprites["pokemon"].setPokemonBitmap(@pokemon)
    drawPage(@page)
    pbFadeInAndShow(@sprites) { pbUpdate }
  end

  def pbStartForgetScene(party, partyindex, move_to_learn)
    create_common_sprites(party, partyindex)
    @page = 2
    new_move = (move_to_learn) ? Pokemon::Move.new(move_to_learn) : nil
    drawSelectedMove(new_move, 0)
    pbFadeInAndShow(@sprites)
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites) { pbUpdate }
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def pbDisplay(text)
    @sprites["messagebox"].text = text
    @sprites["messagebox"].visible = true
    pbPlayDecisionSE
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if @sprites["messagebox"].busy?
        if Input.trigger?(Input::USE)
          pbPlayDecisionSE if @sprites["messagebox"].pausing?
          @sprites["messagebox"].resume
        end
      elsif Input.trigger?(Input::USE) || Input.trigger?(Input::BACK)
        break
      end
    end
    @sprites["messagebox"].visible = false
  end

  def pbConfirm(text)
    ret = -1
    @sprites["messagebox"].text    = text
    @sprites["messagebox"].visible = true
    using(cmdwindow = Window_CommandPokemon.new([_INTL("Yes"), _INTL("No")])) do
      cmdwindow.z       = @viewport.z + 1
      cmdwindow.visible = false
      pbBottomRight(cmdwindow)
      cmdwindow.y -= @sprites["messagebox"].height
      loop do
        Graphics.update
        Input.update
        cmdwindow.visible = true if !@sprites["messagebox"].busy?
        cmdwindow.update
        pbUpdate
        if !@sprites["messagebox"].busy?
          if Input.trigger?(Input::BACK)
            ret = false
            break
          elsif Input.trigger?(Input::USE) && @sprites["messagebox"].resume
            ret = (cmdwindow.index == 0)
            break
          end
        end
      end
    end
    @sprites["messagebox"].visible = false
    return ret
  end

  def pbShowCommands(commands, index = 0)
    ret = -1
    using(cmdwindow = Window_CommandPokemon.new(commands)) do
      cmdwindow.z = @viewport.z + 1
      cmdwindow.index = index
      pbBottomRight(cmdwindow)
      loop do
        Graphics.update
        Input.update
        cmdwindow.update
        pbUpdate
        if Input.trigger?(Input::BACK)
          pbPlayCancelSE
          ret = -1
          break
        elsif Input.trigger?(Input::USE)
          pbPlayDecisionSE
          ret = cmdwindow.index
          break
        end
      end
    end
    return ret
  end

  #-----------------------------------------------------------------------------

  def drawPage(page)
    if @pokemon.egg?
      drawPageEgg
      return
    end
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    @sprites["background"].setBitmap("Graphics/UI/Summary/bg_#{page}")
    @sprites["pokemon"].visible  = true
    @sprites["pokeicon"].visible = false
    # Text at the top of every page
    dex_number = GameData::Species.keys.select { |k| k.is_a?(Symbol) && !k.to_s[/_\d+$/] }.index(@pokemon.species) || -1
    gender_text, gender_color = pbGetGenderText(@pokemon.gender)
    pbDrawTileText(overlay, [
      [sprintf("No.%03d", dex_number + 1), 8, 0],
      [pbGetLevelText(@pokemon.level), 14, 0],
      [gender_text, 18, 0, :left, gender_color],
      [@pokemon.name, 8, 2],
      ["/" + @pokemon.speciesName, 9, 4]
    ])
    imagepos = [["Graphics/UI/Summary/arrows", 192, 96, 0, 0, 16, 16],
                ["Graphics/UI/Summary/arrows", 304, 96, 16, 0, 16, 16]]
    imagepos.push(["Graphics/UI/shiny", 304, 0]) if @pokemon.shiny?
    pbDrawImagePositions(overlay, imagepos)
    # Draw page-specific information
    case page
    when 1 then drawPageOne
    when 2 then drawPageTwo
    when 3 then drawPageThree
    end
  end

  def drawPageEgg
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    @sprites["background"].setBitmap("Graphics/UI/Summary/bg_egg")
    @sprites["pokemon"].visible  = true
    @sprites["pokeicon"].visible = false
    pbDrawTileText(overlay, [
      [_INTL("EGG"), 8, 1],
      [_INTL("IDNo.{1}", "?????"), 8, 3],
      [_INTL("OT/{1}", "?????"), 8, 5]
    ])
    text = _INTL("This EGG needs a lot more time to hatch.")
    text = _INTL("Wonder what's inside? It needs more time, though.") if @pokemon.steps_to_hatch < 10_200
    text = _INTL("It moves around inside sometimes. It must be close to hatching.") if @pokemon.steps_to_hatch < 2550
    text = _INTL("It's making sounds inside. It's going to hatch soon!") if @pokemon.steps_to_hatch < 1275
    pbDrawTileParagraph(overlay, text, 1, 9, 18, 8)
  end

  # Status, type(s) and Exp.
  def drawPageOne
    overlay = @sprites["overlay"].bitmap
    pbDrawHPBar(overlay, 0, 144, @pokemon.hp, @pokemon.totalhp)
    max_level = GameData::GrowthRate.max_level
    next_level = [@pokemon.level + 1, max_level].min
    exp_needed = 0
    exp_needed = @pokemon.growth_rate.minimum_exp_for_level(next_level) - @pokemon.exp if @pokemon.level < max_level
    textpos = [
      [sprintf("%d/%d", @pokemon.hp, @pokemon.totalhp), 8, 10, :right],
      [_INTL("STATUS/"), 0, 12],
      [pbGetStatusText(@pokemon) || _INTL("OK"), 8.5, 13, :right],
      [_INTL("TYPE/"), 0, 14],
      [_INTL("EXP POINTS"), 10, 9],
      [@pokemon.exp.to_s, 19.75, 10, :right],
      [_INTL("LEVEL UP"), 10, 12],
      [exp_needed.to_s, 19.75, 13, :right],
      [_INTL("TO {1}", pbGetLevelText(next_level)), 19.75, 14, :right]
    ]
    textpos.push([_INTL("PKRS"), 1, 13]) if @pokemon.pokerusStage == 1
    @pokemon.types.first(2).each_with_index do |type, i|
      textpos.push([GameData::Type.get(type).name.upcase, 1, 15 + i])
    end
    pbDrawTileText(overlay, textpos)
    # Exp bar fills from right to left
    pbDrawImagePositions(overlay, [["Graphics/UI/exp_bar", 160, 256]])
    if @pokemon.level < max_level
      width = ((@pokemon.exp_fraction * 128) / 2).round * 2
      pbDrawImagePositions(overlay, [["Graphics/UI/exp_bar_fill", 304 - width, 256, 0, 0, width, 16]]) if width > 0
    end
  end

  # Held item and moves
  def drawPageTwo
    overlay = @sprites["overlay"].bitmap
    item_name = (@pokemon.hasItem?) ? @pokemon.item.name : "---"
    textpos = [
      [_INTL("ITEM"), 0, 8],
      [pbCropText(overlay, item_name, 192), 8, 8],
      [_INTL("MOVE"), 0, 10]
    ]
    Pokemon::MAX_MOVES.times do |i|
      move = @pokemon.moves[i]
      textpos.push([(move) ? pbCropText(overlay, move.name, 192) : "-", 8, 10 + (i * 2)])
      textpos.push([pp_text(move), 19.75, 11 + (i * 2), :right])
    end
    pbDrawTileText(overlay, textpos)
  end

  # Original Trainer and stats
  def drawPageThree
    overlay = @sprites["overlay"].bitmap
    owner = @pokemon.owner
    has_owner = !owner.name.empty?
    gender_text, gender_color = pbGetGenderText(owner.gender)
    textpos = [
      [_INTL("IDNo."), 0, 9],
      [(has_owner) ? sprintf("%05d", owner.public_id) : "?????", 2, 10],
      [_INTL("OT/"), 0, 12],
      [pbCropText(overlay, (has_owner) ? owner.name : _INTL("RENTAL"), 112), 2, 13],
      [gender_text, 9, 13, :left, gender_color],
      [_INTL("ATTACK"), 11, 8],   [@pokemon.attack.to_s, 19.75, 9, :right],
      [_INTL("DEFENSE"), 11, 10], [@pokemon.defense.to_s, 19.75, 11, :right],
      [_INTL("SPCL.ATK"), 11, 12], [@pokemon.spatk.to_s, 19.75, 13, :right],
      [_INTL("SPCL.DEF"), 11, 14], [@pokemon.spdef.to_s, 19.75, 15, :right],
      [_INTL("SPEED"), 11, 16],   [@pokemon.speed.to_s, 19.75, 17, :right]
    ]
    pbDrawTileText(overlay, textpos)
  end

  def pp_text(move)
    return "--" if !move
    return _INTL("PP {1}", "--") if move.total_pp <= 0
    return _INTL("PP {1}/{2}", move.pp, move.total_pp)
  end

  #-----------------------------------------------------------------------------

  # Lists all moves, and shows the details of the one with the given index. The
  # move to learn is listed after the Pokémon's moves.
  def drawSelectedMove(move_to_learn, index, swap_index = -1)
    @sprites["pokemon"].visible = false if @sprites["pokemon"]
    @sprites["pokeicon"].pokemon = @pokemon
    @sprites["pokeicon"].visible = true
    @sprites["background"].setBitmap("Graphics/UI/bg")
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    pbDrawTileFrame(overlay, 0, 2, 20, 8)
    pbDrawTileFrame(overlay, 0, 10, 20, 8)
    textpos = [[@pokemon.name, 5, 1], [pbGetLevelText(@pokemon.level), 19.5, 1, :right]]
    moves = @pokemon.moves.first(Pokemon::MAX_MOVES)
    moves += Array.new(Pokemon::MAX_MOVES - moves.length)
    moves.push(move_to_learn) if move_to_learn
    # Spread the moves over the whole box
    first_y, spacing = (move_to_learn) ? [3, 1.25] : [3.25, 1.5]
    moves.each_with_index do |move, i|
      tile_y = first_y + (i * spacing)
      textpos.push(["→", 1, tile_y]) if i == index
      textpos.push(["↓", 1, tile_y]) if i == swap_index && i != index
      textpos.push([(move) ? pbCropText(overlay, move.name, 180) : "-", 2, tile_y, :left,
                    (i == Pokemon::MAX_MOVES) ? TileDrawing::BLUE : TileDrawing::BLACK])
      textpos.push([(move) ? "#{move.pp}/#{move.total_pp}" : "--", 19, tile_y, :right])
    end
    move = moves[index]
    if move
      power = move.display_damage(@pokemon)
      accuracy = move.display_accuracy(@pokemon)
      category = [_INTL("PHYS"), _INTL("SPCL"), _INTL("STAT")][move.display_category(@pokemon)]
      type_name = GameData::Type.get(move.display_type(@pokemon)).name.upcase
      textpos.push([_INTL("{1}/{2}", type_name, category), 1, 11])
      textpos.push([_INTL("POW/{1}", (power == 0) ? "---" : (power == 1) ? "???" : power), 1, 12])
      textpos.push([_INTL("ACC/{1}", (accuracy == 0) ? "---" : accuracy), 11, 12])
    end
    pbDrawTileText(overlay, textpos)
    pbDrawTileParagraph(overlay, move.description, 1, 13, 18, 4) if move
  end

  def pbGoToPrevious
    newindex = @partyindex
    while newindex > 0
      newindex -= 1
      if @party[newindex] && (@page == 1 || !@party[newindex].egg?)
        @partyindex = newindex
        break
      end
    end
  end

  def pbGoToNext
    newindex = @partyindex
    while newindex < @party.length - 1
      newindex += 1
      if @party[newindex] && (@page == 1 || !@party[newindex].egg?)
        @partyindex = newindex
        break
      end
    end
  end

  def pbChangePokemon
    @pokemon = @party[@partyindex]
    @sprites["pokemon"].setPokemonBitmap(@pokemon)
    pbSEStop
    @pokemon.play_cry
  end

  def pbMoveSelection
    index = 0
    swap_index = -1
    drawSelectedMove(nil, index)
    loop do
      Graphics.update
      Input.update
      pbUpdate
      old_index = index
      if Input.trigger?(Input::BACK)
        (swap_index >= 0) ? pbPlayCancelSE : pbPlayCloseMenuSE
        break if swap_index < 0
        swap_index = -1
        drawSelectedMove(nil, index)
      elsif Input.trigger?(Input::USE)
        next if @pokemon.shadowPokemon?
        pbPlayDecisionSE
        if swap_index >= 0
          @pokemon.moves[swap_index], @pokemon.moves[index] = @pokemon.moves[index], @pokemon.moves[swap_index]
          swap_index = -1
        else
          swap_index = index
        end
        drawSelectedMove(nil, index, swap_index)
      elsif Input.repeat?(Input::UP)
        index = (index - 1) % @pokemon.numMoves
      elsif Input.repeat?(Input::DOWN)
        index = (index + 1) % @pokemon.numMoves
      end
      next if index == old_index
      pbPlayCursorSE
      drawSelectedMove(nil, index, swap_index)
    end
  end

  def pbOptions
    dorefresh = false
    commands = []
    cmdGiveItem = -1
    cmdTakeItem = -1
    cmdPokedex  = -1
    if !@pokemon.egg?
      commands[cmdGiveItem = commands.length] = _INTL("Give item")
      commands[cmdTakeItem = commands.length] = _INTL("Take item") if @pokemon.hasItem?
      commands[cmdPokedex = commands.length]  = _INTL("Pokédex") if $player.has_pokedex
    end
    commands[commands.length] = _INTL("Cancel")
    command = pbShowCommands(commands)
    if cmdGiveItem >= 0 && command == cmdGiveItem
      item = nil
      pbFadeOutIn do
        scene = PokemonBag_Scene.new
        screen = PokemonBagScreen.new(scene, $bag)
        item = screen.pbChooseItemScreen(proc { |itm| GameData::Item.get(itm).can_hold? })
      end
      dorefresh = pbGiveItemToPokemon(item, @pokemon, self, @partyindex) if item
    elsif cmdTakeItem >= 0 && command == cmdTakeItem
      dorefresh = pbTakeItemFromPokemon(@pokemon, self)
    elsif cmdPokedex >= 0 && command == cmdPokedex
      $player.pokedex.register_last_seen(@pokemon)
      pbFadeOutIn do
        scene = PokemonPokedexInfo_Scene.new
        screen = PokemonPokedexInfoScreen.new(scene)
        screen.pbStartSceneSingle(@pokemon.species)
      end
      dorefresh = true
    end
    return dorefresh
  end

  def pbChooseMoveToForget(move_to_learn)
    new_move = (move_to_learn) ? Pokemon::Move.new(move_to_learn) : nil
    # The move to learn is always listed in the fifth place
    options = (0...@pokemon.numMoves).to_a
    options.push(Pokemon::MAX_MOVES) if new_move
    index = 0
    drawSelectedMove(new_move, options[index])
    loop do
      Graphics.update
      Input.update
      pbUpdate
      old_index = index
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE if new_move
        return -1
      elsif Input.trigger?(Input::USE)
        pbPlayDecisionSE
        break
      elsif Input.repeat?(Input::UP)
        index = (index - 1) % options.length
      elsif Input.repeat?(Input::DOWN)
        index = (index + 1) % options.length
      end
      next if index == old_index
      pbPlayCursorSE
      drawSelectedMove(new_move, options[index])
    end
    return (options[index] == Pokemon::MAX_MOVES) ? -1 : options[index]
  end

  def pbScene
    @pokemon.play_cry
    loop do
      Graphics.update
      Input.update
      pbUpdate
      dorefresh = false
      if Input.trigger?(Input::ACTION)
        pbSEStop
        @pokemon.play_cry
      elsif Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        if @page == 2 && !@pokemon.egg?
          pbPlayDecisionSE
          pbMoveSelection
          dorefresh = true
        elsif !@inbattle
          pbPlayDecisionSE
          dorefresh = pbOptions
        end
      elsif Input.trigger?(Input::UP) && @partyindex > 0
        oldindex = @partyindex
        pbGoToPrevious
        if @partyindex != oldindex
          pbChangePokemon
          dorefresh = true
        end
      elsif Input.trigger?(Input::DOWN) && @partyindex < @party.length - 1
        oldindex = @partyindex
        pbGoToNext
        if @partyindex != oldindex
          pbChangePokemon
          dorefresh = true
        end
      elsif (Input.trigger?(Input::LEFT) || Input.trigger?(Input::RIGHT)) && !@pokemon.egg?
        @page += (Input.trigger?(Input::LEFT)) ? -1 : 1
        @page = PAGE_COUNT if @page < 1
        @page = 1 if @page > PAGE_COUNT
        pbSEPlay("GUI summary change page")
        dorefresh = true
      end
      drawPage(@page) if dorefresh
    end
    return @partyindex
  end
end

#===============================================================================
#
#===============================================================================
class PokemonSummaryScreen
  def initialize(scene, inbattle = false)
    @scene = scene
    @inbattle = inbattle
  end

  def pbStartScreen(party, partyindex)
    @scene.pbStartScene(party, partyindex, @inbattle)
    ret = @scene.pbScene
    @scene.pbEndScene
    return ret
  end

  def pbStartForgetScreen(party, partyindex, move_to_learn)
    ret = -1
    @scene.pbStartForgetScene(party, partyindex, move_to_learn)
    loop do
      ret = @scene.pbChooseMoveToForget(move_to_learn)
      break if ret < 0 || !move_to_learn
      break if $DEBUG || !party[partyindex].moves[ret].hidden_move?
      pbMessage(_INTL("HM moves can't be forgotten now.")) { @scene.pbUpdate }
    end
    @scene.pbEndScene
    return ret
  end

  def pbStartChooseMoveScreen(party, partyindex, message)
    ret = -1
    @scene.pbStartForgetScene(party, partyindex, nil)
    pbMessage(message) { @scene.pbUpdate }
    loop do
      ret = @scene.pbChooseMoveToForget(nil)
      break if ret >= 0
      pbMessage(_INTL("You must choose a move!")) { @scene.pbUpdate }
    end
    @scene.pbEndScene
    return ret
  end
end

#===============================================================================
#
#===============================================================================
def pbChooseMove(pokemon, variableNumber, nameVarNumber)
  return if !pokemon
  ret = -1
  pbFadeOutIn do
    scene = PokemonSummary_Scene.new
    screen = PokemonSummaryScreen.new(scene)
    ret = screen.pbStartForgetScreen([pokemon], 0, nil)
  end
  $game_variables[variableNumber] = ret
  if ret >= 0
    $game_variables[nameVarNumber] = pokemon.moves[ret].name
  else
    $game_variables[nameVarNumber] = ""
  end
  $game_map.need_refresh = true if $game_map
end
