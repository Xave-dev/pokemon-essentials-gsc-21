#===============================================================================
# Pokémon Storage System
# Shows the contents of a Box, or the player's party, as a list. Boxes can be
# numbered from 0 onwards; -1 is the party.
#===============================================================================
class PokemonStorageScene
  VISIBLE_ROWS = 5
  PARTY        = -1

  attr_reader :box

  def pbStartBox(screen, command)
    @screen  = screen
    @storage = screen.storage
    @box     = (command == 2) ? PARTY : @storage.currentBox
    # Whether the player can change what is being shown
    @can_change_box = (command == 0)
    @index = 0
    @top   = 0
    @moving = nil
    @help_text = ""
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    addBackgroundOrColoredPlane(@sprites, "background", "bg", TileDrawing::WHITE, @viewport)
    @sprites["pokemon"] = PokemonSprite.new(@viewport)
    @sprites["pokemon"].setOffset(PictureOrigin::CENTER)
    @sprites["pokemon"].x = 72
    @sprites["pokemon"].y = 120
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
    @sprites["cursor"] = IconSprite.new(140, 0, @viewport)
    @sprites["cursor"].setBitmap("Graphics/UI/Storage/cursor")
    @sprites["insert"] = IconSprite.new(140, 0, @viewport)
    @sprites["insert"].setBitmap("Graphics/UI/Storage/cursor_insert")
    pbRefresh
    pbFadeInAndShow(@sprites)
  end

  def pbCloseBox
    pbFadeOutAndHide(@sprites)
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def update
    pbUpdateSpriteHash(@sprites)
  end

  # Returns the positions in the shown Box which have a Pokémon in them.
  def slots
    return (0...@storage.maxPokemon(@box)).find_all { |i| @storage[@box, i] }
  end

  def selected_pokemon
    return @moving[2] if @moving
    slot = slots[@index]
    return (slot) ? @storage[@box, slot] : nil
  end

  #-----------------------------------------------------------------------------

  def pbRefresh
    positions = slots
    @index = [[@index, positions.length].min, 0].max
    @top = @index if @index < @top
    @top = @index - VISIBLE_ROWS + 1 if @index >= @top + VISIBLE_ROWS
    @top = [@top, [positions.length - VISIBLE_ROWS + 1, 0].max].min
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    # Frames
    pbDrawTileFrame(overlay, 8, 2, 12, 12)
    pbDrawTileFrame(overlay, 8, 0, 12, 3)
    pbDrawTileFrame(overlay, 0, 15, 20, 3)
    # Name of the Box
    box_name = (@box == PARTY) ? _INTL("PARTY κΜ") : @storage[@box].name
    textpos = [[pbCropText(overlay, box_name, 144), 10, 1], [@help_text, 1, 16]]
    if @can_change_box
      pbDrawImagePositions(overlay, [["Graphics/UI/Storage/arrows", 128, 16, 0, 0, 16, 16],
                                     ["Graphics/UI/Storage/arrows", 304, 16, 16, 0, 16, 16]])
    end
    # List of Pokémon
    VISIBLE_ROWS.times do |i|
      row = @top + i
      break if row > positions.length
      if row == positions.length
        textpos.push([_INTL("CANCEL"), 9, 4 + (i * 2)]) if !@moving
      else
        textpos.push([@storage[@box, positions[row]].name, 9, 4 + (i * 2)])
      end
    end
    # Selected Pokémon
    pokemon = selected_pokemon
    @sprites["pokemon"].visible = !pokemon.nil?
    if pokemon
      @sprites["pokemon"].setPokemonBitmap(pokemon)
      if !pokemon.egg?
        gender = pbGetGenderText(pokemon.gender)
        textpos.push([pbGetLevelText(pokemon.level), 1, 12])
        textpos.push([gender[0], 5, 12, :left, gender[1]])
        textpos.push([pokemon.speciesName, 1, 14])
        if pokemon.item
          icon = (pokemon.mail) ? "icon_mail" : "icon_item"
          pbDrawImagePositions(overlay, [["Graphics/UI/Party/#{icon}", 112, 192]])
        end
      end
    end
    pbDrawTileText(overlay, textpos)
    # Cursors
    @sprites["cursor"].visible = !@moving
    @sprites["cursor"].y       = 44 + ((@index - @top) * 32)
    @sprites["insert"].visible = !@moving.nil?
    @sprites["insert"].y       = 52 + ((@index - @top) * 32)
  end

  def pbHardRefresh
    pbRefresh
  end

  def pbSetHelpText(text)
    @help_text = text
    pbRefresh
  end

  #-----------------------------------------------------------------------------

  # Returns [box, slot, row], or nil if cancelled. When moving a Pokémon, slot is
  # nil if the end of the list was chosen.
  def pbSelectPokemon(help_text)
    pbSetHelpText(help_text)
    loop do
      Graphics.update
      Input.update
      update
      count = slots.length
      if Input.repeat?(Input::UP) && @index > 0
        pbPlayCursorSE
        @index -= 1
        pbRefresh
      elsif Input.repeat?(Input::DOWN) && @index < count
        pbPlayCursorSE
        @index += 1
        pbRefresh
      elsif @can_change_box && (Input.repeat?(Input::LEFT) || Input.repeat?(Input::RIGHT))
        pbPlayCursorSE
        pbChangeShownBox((Input.repeat?(Input::LEFT)) ? -1 : 1)
      elsif Input.trigger?(Input::BACK)
        pbPlayCancelSE
        return nil
      elsif Input.trigger?(Input::USE)
        pbPlayDecisionSE
        return nil if @index >= count && !@moving
        return [@box, slots[@index], @index]
      end
    end
  end

  # The party is found before the first Box.
  def pbChangeShownBox(direction)
    @box = ((@box + 1 + direction) % (@storage.maxBoxes + 1)) - 1
    @index = 0
    @top   = 0
    pbRefresh
  end

  # box and slot are those of the Pokémon that is about to be moved.
  def pbStartMoving(box, slot)
    @moving = [box, slot, @storage[box, slot]]
  end

  def pbStopMoving
    @moving = nil
    pbRefresh
  end

  def pbDisplay(message)
    pbPlayDecisionSE
    old_text = @help_text
    pbSetHelpText(message)
    loop do
      Graphics.update
      Input.update
      update
      break if Input.trigger?(Input::USE) || Input.trigger?(Input::BACK)
    end
    pbSetHelpText(old_text)
    Input.update
  end

  def pbShowCommands(message, commands, index = 0)
    old_text = @help_text
    pbSetHelpText(message)
    ret = -1
    window = Window_CommandPokemon.new(commands)
    window.viewport = @viewport
    window.z        = @viewport.z + 1
    window.index    = index
    window.height   = 240 if window.height > 240
    window.x        = Graphics.width - window.width
    window.y        = 240 - window.height
    loop do
      Graphics.update
      Input.update
      window.update
      update
      if Input.trigger?(Input::BACK)
        pbPlayCancelSE
        break
      elsif Input.trigger?(Input::USE)
        pbPlayDecisionSE
        ret = window.index
        break
      end
    end
    window.dispose
    Input.update
    pbSetHelpText(old_text)
    return ret
  end

  def pbRelease(_selected, _heldpoke); end

  def pbSummary(selected, _heldpoke = nil)
    old_sprites = pbFadeOutAndHide(@sprites)
    scene = PokemonSummary_Scene.new
    screen = PokemonSummaryScreen.new(scene)
    if selected[0] == PARTY
      screen.pbStartScreen(@storage.party, selected[1])
    else
      box = @storage[selected[0]]
      new_index = screen.pbStartScreen(slots.map { |slot| box[slot] }, slots.index(selected[1]))
      @index = new_index if new_index
    end
    pbRefresh
    pbFadeInAndShow(@sprites, old_sprites)
    pbRefresh
  end
end

#===============================================================================
#
#===============================================================================
class PokemonStorageScreen
  attr_reader :scene
  attr_reader :storage
  attr_accessor :heldpkmn

  def initialize(scene, storage)
    @scene    = scene
    @storage  = storage
    @heldpkmn = nil
  end

  # 0 = Move Pokémon, 1 = Withdraw, 2 = Deposit
  def pbStartScreen(command)
    $game_temp.in_storage = true
    @scene.pbStartBox(self, command)
    loop do
      selected = @scene.pbSelectPokemon(_INTL("Choose a κΜ."))
      break if !selected
      pokemon = @storage[selected[0], selected[1]]
      commands = {}
      case command
      when 0 then commands[:move]     = _INTL("MOVE")
      when 1 then commands[:withdraw] = _INTL("WITHDRAW")
      when 2 then commands[:deposit]  = _INTL("DEPOSIT")
      end
      commands[:stats]   = _INTL("STATS")
      commands[:release] = _INTL("RELEASE") if command != 0
      commands[:debug]   = _INTL("DEBUG") if $DEBUG
      commands[:cancel]  = _INTL("CANCEL")
      choice = pbShowCommands(_INTL("What's up?"), commands.values)
      next if choice < 0
      case commands.keys[choice]
      when :move     then pbMove(selected)
      when :withdraw then pbWithdraw(selected)
      when :deposit  then pbStore(selected)
      when :stats    then pbSummary(selected)
      when :release  then pbRelease(selected)
      when :debug    then pbPokemonDebug(pokemon, selected, nil)
      end
    end
    @scene.pbCloseBox
    $game_temp.in_storage = false
  end

  # Returns [box, slot] or nil.
  def pbChoosePokemon(_party = nil)
    $game_temp.in_storage = true
    @scene.pbStartBox(self, 0)
    ret = nil
    loop do
      selected = @scene.pbSelectPokemon(_INTL("Choose a κΜ."))
      break if !selected
      case pbShowCommands(_INTL("What's up?"), [_INTL("SELECT"), _INTL("STATS"), _INTL("CANCEL")])
      when 0
        ret = selected[0, 2]
        break
      when 1
        pbSummary(selected)
      end
    end
    @scene.pbCloseBox
    $game_temp.in_storage = false
    return ret
  end

  # For debug purposes.
  def pbUpdate
    @scene.update
  end

  def pbHardRefresh
    @scene.pbHardRefresh
  end

  def pbRefreshSingle(_i)
    @scene.pbRefresh
  end

  def pbDisplay(message)
    @scene.pbDisplay(message)
  end

  def pbConfirm(str)
    return pbShowCommands(str, [_INTL("YES"), _INTL("NO")]) == 0
  end

  def pbShowCommands(msg, commands, index = 0)
    return @scene.pbShowCommands(msg, commands, index)
  end

  def pbAble?(pokemon)
    pokemon && !pokemon.egg? && pokemon.hp > 0
  end

  def pbAbleCount
    return @storage.party.count { |pkmn| pbAble?(pkmn) }
  end

  def pbHeldPokemon
    return @heldpkmn
  end

  #-----------------------------------------------------------------------------

  def pbWithdraw(selected)
    if @storage.party_full?
      pbPlayBuzzerSE
      pbDisplay(_INTL("The party's full!"))
      return false
    end
    pokemon = @storage[selected[0], selected[1]]
    @storage.pbMove(-1, -1, selected[0], selected[1])
    @scene.pbRefresh
    pbDisplay(_INTL("Got {1}.", pokemon.name))
    return true
  end

  # Returns whether a Pokémon can be moved from the party to a Box.
  def pbCanLeaveParty?(pokemon)
    if pbAbleCount <= 1 && pbAble?(pokemon)
      pbPlayBuzzerSE
      pbDisplay(_INTL("It's your last κΜ!"))
      return false
    elsif pokemon.mail
      pbPlayBuzzerSE
      pbDisplay(_INTL("Remove MAIL."))
      return false
    elsif pokemon.cannot_store
      pbPlayBuzzerSE
      pbDisplay(_INTL("{1} can't be stored!", pokemon.name))
      return false
    end
    return true
  end

  def pbHealStoredPokemon(pokemon)
    return if !Settings::HEAL_STORED_POKEMON
    old_ready_evo = pokemon.ready_to_evolve
    pokemon.heal
    pokemon.ready_to_evolve = old_ready_evo
  end

  def pbStore(selected)
    pokemon = @storage[selected[0], selected[1]]
    return false if !pbCanLeaveParty?(pokemon)
    box = @storage.currentBox
    if @storage.pbFirstFreePos(box) < 0
      pbPlayBuzzerSE
      pbDisplay(_INTL("The BOX is full."))
      return false
    end
    pbHealStoredPokemon(pokemon)
    @storage.pbMove(box, -1, -1, selected[1])
    @scene.pbRefresh
    pbDisplay(_INTL("Stored {1}.", pokemon.name))
    return true
  end

  # Moves a Pokémon to a place in the same or another Box, or in the party.
  def pbMove(selected)
    from_box, from_slot = selected
    pokemon = @storage[from_box, from_slot]
    @scene.pbStartMoving(from_box, from_slot)
    loop do
      target = @scene.pbSelectPokemon(_INTL("Move to where?"))
      break if !target
      to_box, _to_slot, row = target
      if to_box != from_box
        if from_box == -1
          next if !pbCanLeaveParty?(pokemon)
        end
        is_full = (to_box == -1) ? @storage.party_full? : @storage.pbFirstFreePos(to_box) < 0
        if is_full
          pbPlayBuzzerSE
          pbDisplay(_INTL("There's no room!"))
          next
        end
        pbHealStoredPokemon(pokemon) if to_box >= 0
      elsif row > pbListPokemon(from_box).index(pokemon)
        row -= 1
      end
      pbSetPokemon(from_box, pbListPokemon(from_box) - [pokemon])
      pbSetPokemon(to_box, pbListPokemon(to_box).insert(row, pokemon))
      break
    end
    @scene.pbStopMoving
  end

  def pbListPokemon(box)
    return @storage.party.clone if box == -1
    return (0...@storage.maxPokemon(box)).map { |i| @storage[box, i] }.compact
  end

  def pbSetPokemon(box, list)
    if box == -1
      @storage.party.replace(list)
    else
      @storage.maxPokemon(box).times { |i| @storage[box, i] = list[i] }
    end
  end

  def pbRelease(selected, _heldpoke = nil)
    box, index = selected
    pokemon = @storage[box, index]
    return if !pokemon
    if pokemon.egg?
      pbPlayBuzzerSE
      pbDisplay(_INTL("No releasing EGGS!"))
      return
    elsif pokemon.cannot_release
      pbPlayBuzzerSE
      pbDisplay(_INTL("{1} won't leave!", pokemon.name))
      return
    end
    return if box == -1 && !pbCanLeaveParty?(pokemon)
    return if pbShowCommands(_INTL("Release κΜ?"), [_INTL("NO"), _INTL("YES")]) != 1
    @storage.pbDelete(box, index)
    @scene.pbRefresh
    pbDisplay(_INTL("Released κΜ."))
    pbDisplay(_INTL("Bye, {1}!", pokemon.name))
  end

  def pbSummary(selected, _heldpoke = nil)
    @scene.pbSummary(selected)
  end

  def pbChooseMove(pkmn, helptext, index = 0)
    movenames = pkmn.moves.map { |move| move.name }
    return pbShowCommands(helptext, movenames, index)
  end

  #-----------------------------------------------------------------------------

  # Choose which Box Pokémon are stored in, or rename one.
  def pbChangeBox
    index = @storage.currentBox
    loop do
      names = (0...@storage.maxBoxes).map { |i| "#{@storage[i].name}" }
      names.push(_INTL("CANCEL"))
      index = pbMessage(_INTL("Choose a BOX."), names, -1, nil, index)
      break if index < 0 || index >= @storage.maxBoxes
      case pbMessage(_INTL("What's up?"), [_INTL("SWITCH"), _INTL("NAME"), _INTL("CANCEL")], -1)
      when 0
        @storage.currentBox = index
        pbMessage(_INTL("{1} is now in use.", @storage[index].name))
        break
      when 1
        new_name = pbEnterBoxName(_INTL("BOX name?"), 0, 9, @storage[index].name)
        @storage[index].name = new_name if new_name && !new_name.empty?
      end
    end
  end
end
