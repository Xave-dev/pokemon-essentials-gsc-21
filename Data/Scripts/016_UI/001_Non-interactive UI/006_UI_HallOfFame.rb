#===============================================================================
# Hall of Fame
# Shows the player's party and then the player. Entries can be seen in a PC.
#===============================================================================
class HallOfFame_Scene
  # Seconds that each Pokémon is shown for.
  ENTRY_WAIT_TIME    = 3.0
  # Maximum number of entries that are saved.
  HALL_ENTRIES_LIMIT = 30
  HALL_OF_FAME_BGM   = "Hall of Fame"

  def pbStartScene
    @sprites = {}
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    addBackgroundOrColoredPlane(@sprites, "background", "bg", TileDrawing::WHITE, @viewport)
    @sprites["picture"] = PokemonSprite.new(@viewport)
    @sprites["picture"].setOffset(PictureOrigin::CENTER)
    @sprites["picture"].x = Graphics.width / 2
    @sprites["picture"].y = 136
    @sprites["trainer"] = IconSprite.new(200, 64, @viewport)
    @sprites["trainer"].visible = false
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
  end

  def pbStartSceneEntry
    pbStartScene
    pbBGMPlay(HALL_OF_FAME_BGM)
    pbSaveHallEntry
    pbDrawPokemon(@entry[0], _INTL("New Hall of Famer!"))
    pbFadeInAndShow(@sprites) { pbUpdate }
    @sprites["trainer"].visible = false
  end

  def pbStartScenePC
    pbStartScene
    @hall_index = $PokemonGlobal.hallOfFame.length - 1
    @entry = $PokemonGlobal.hallOfFame[@hall_index]
    @party_index = 0
    pbDrawPokemon(@entry[0], pbGetEntryTitle)
    pbFadeInAndShow(@sprites) { pbUpdate }
    @sprites["trainer"].visible = false
  end

  def pbEndScene
    pbBGMFade(1.0) if @entering
    pbFadeOutAndHide(@sprites) { pbUpdate }
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbSaveHallEntry
    @entering = true
    @entry = $player.party.map { |pkmn| pkmn.clone }
    $PokemonGlobal.hallOfFame.push(@entry)
    $PokemonGlobal.hallOfFameLastNumber += 1
    $PokemonGlobal.hallOfFame.shift while $PokemonGlobal.hallOfFame.length > HALL_ENTRIES_LIMIT
  end

  def pbGetEntryTitle
    number = $PokemonGlobal.hallOfFameLastNumber - $PokemonGlobal.hallOfFame.length + @hall_index + 1
    return _INTL("{1}-Time Famer", number)
  end

  def pbDrawPokemon(pokemon, title)
    @sprites["trainer"].visible = false
    @sprites["picture"].visible = true
    @sprites["picture"].setPokemonBitmap(pokemon)
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    pbDrawTileFrame(overlay, 0, 0, 20, 4)
    pbDrawTileFrame(overlay, 0, 12, 20, 6)
    textpos = [[title, 10, 2, :center]]
    if pokemon.egg?
      textpos.push([_INTL("EGG"), 1, 14])
    else
      number = GameData::Species.keys.index(pokemon.species) || 0
      gender = pbGetGenderText(pokemon.gender)
      textpos.push([sprintf("No.%03d", number + 1), 1, 13])
      textpos.push([pokemon.speciesName, 7, 13])
      textpos.push([gender[0], 18, 13, :left, gender[1]])
      textpos.push(["/" + pokemon.name, 8, 14])
      textpos.push([pbGetLevelText(pokemon.level), 1, 16])
      textpos.push([_INTL("ID No.{1}", sprintf("%05d", pokemon.owner.public_id)), 19, 16, :right])
    end
    pbDrawTileText(overlay, textpos)
  end

  def pbDrawTrainer
    @sprites["picture"].visible = false
    @sprites["trainer"].setBitmap(GameData::TrainerType.player_front_sprite_filename($player.trainer_type))
    @sprites["trainer"].visible = true
    totalsec = $stats.play_time.to_i
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    pbDrawTileFrame(overlay, 0, 2, 12, 9)
    pbDrawTileFrame(overlay, 0, 12, 20, 6)
    pbDrawTileText(overlay, [
      [$player.name, 1, 4],
      [_INTL("ID No.{1}", sprintf("%05d", $player.public_ID)), 1, 6],
      [_INTL("PLAY TIME"), 1, 8],
      [sprintf("%d:%02d", totalsec / 3600, (totalsec / 60) % 60), 11, 9, :right],
      [_INTL("LEAGUE CHAMPION!"), 10, 14, :center],
      [_INTL("CONGRATULATIONS!"), 10, 16, :center]
    ])
  end

  # Waits for a while, or until a key is pressed.
  def pbWaitEntry(seconds = ENTRY_WAIT_TIME)
    timer_start = System.uptime
    loop do
      Graphics.update
      Input.update
      pbUpdate
      break if System.uptime - timer_start >= seconds
      break if System.uptime - timer_start >= 0.5 && Input.trigger?(Input::USE)
    end
  end

  def pbAnimationLoop
    @entry.each do |pokemon|
      pbDrawPokemon(pokemon, _INTL("New Hall of Famer!"))
      pokemon.play_cry if !pokemon.egg?
      pbWaitEntry
    end
    pbDrawTrainer
    pbWaitEntry(ENTRY_WAIT_TIME * 2)
  end

  def pbPCSelection
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        # Show the next Pokémon, or the previous entry
        @party_index += 1
        if @party_index >= @entry.length
          @party_index = 0
          @hall_index -= 1
          break if @hall_index < 0
          @entry = $PokemonGlobal.hallOfFame[@hall_index]
        end
        pbPlayCursorSE
        pbDrawPokemon(@entry[@party_index], pbGetEntryTitle)
      end
    end
  end
end

#===============================================================================
#
#===============================================================================
class HallOfFameScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreenEntry
    @scene.pbStartSceneEntry
    @scene.pbAnimationLoop
    @scene.pbEndScene
  end

  def pbStartScreenPC
    @scene.pbStartScenePC
    @scene.pbPCSelection
    @scene.pbEndScene
  end
end

#===============================================================================
#
#===============================================================================
MenuHandlers.add(:pc_menu, :hall_of_fame, {
  "name"      => _INTL("HALL OF FAME"),
  "order"     => 40,
  "condition" => proc { next $PokemonGlobal.hallOfFameLastNumber > 0 },
  "effect"    => proc { |menu|
    pbMessage("\\se[PC access]" + _INTL("Accessed the Hall of Fame."))
    pbHallOfFamePC
    next false
  }
})

#===============================================================================
#
#===============================================================================
class PokemonGlobalMetadata
  attr_writer :hallOfFame
  # Number necessary if hallOfFame array reach in its size limit
  attr_writer :hallOfFameLastNumber

  def hallOfFame
    @hallOfFame = [] if !@hallOfFame
    return @hallOfFame
  end

  def hallOfFameLastNumber
    return @hallOfFameLastNumber || 0
  end
end

#===============================================================================
#
#===============================================================================
def pbHallOfFameEntry
  scene = HallOfFame_Scene.new
  screen = HallOfFameScreen.new(scene)
  screen.pbStartScreenEntry
end

def pbHallOfFamePC
  scene = HallOfFame_Scene.new
  screen = HallOfFameScreen.new(scene)
  screen.pbStartScreenPC
end
