#===============================================================================
#
#===============================================================================
class PokemonTrade_Scene
  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbStartScreen(pokemon, pokemon2, trader1, trader2)
    @pokemon  = pokemon
    @pokemon2 = pokemon2
    @trader1  = trader1
    @trader2  = trader2
    @sprites = {}
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    addBackgroundOrColoredPlane(@sprites, "background", "bg", TileDrawing::WHITE, @viewport)
    [[pokemon, "pokemon1"], [pokemon2, "pokemon2"]].each do |pkmn, key|
      @sprites[key] = PokemonSprite.new(@viewport)
      @sprites[key].setOffset(PictureOrigin::CENTER)
      @sprites[key].setPokemonBitmap(pkmn, false)
      @sprites[key].x = Graphics.width / 2
      @sprites[key].y = 104
    end
    @sprites["pokemon2"].visible = false
    @sprites["ball"] = IconSprite.new(0, 0, @viewport)
    @sprites["ball"].setBitmap("Graphics/Battle animations/ball_POKEBALL")
    @sprites["ball"].src_rect.set(0, 0, 32, 32) if @sprites["ball"].bitmap.width >= 32
    @sprites["ball"].x = (Graphics.width - 32) / 2
    @sprites["ball"].y = 128
    @sprites["ball"].visible = false
    @sprites["msgwindow"] = pbCreateMessageWindow(@viewport)
    pbFadeInAndShow(@sprites)
  end

  def pbWaitFrames(seconds)
    timer_start = System.uptime
    until System.uptime - timer_start >= seconds
      Graphics.update
      Input.update
      pbUpdate
      yield (System.uptime - timer_start) / seconds if block_given?
    end
  end

  # The player's Pokémon goes into its ball, which leaves the screen.
  def pbScene1
    pbSEPlay("Battle recall")
    @sprites["pokemon1"].visible = false
    @sprites["ball"].visible = true
    pbWaitFrames(0.5)
    pbSEPlay("Battle ball drop")
    start_y = @sprites["ball"].y
    pbWaitFrames(0.8) { |delta| @sprites["ball"].y = start_y - ((start_y + 32) * delta) }
    @sprites["ball"].visible = false
  end

  # The ball of the received Pokémon arrives and opens.
  def pbScene2
    @sprites["ball"].visible = true
    pbWaitFrames(0.8) { |delta| @sprites["ball"].y = -32 + ((128 + 32) * delta) }
    @sprites["ball"].y = 128
    pbSEPlay("Battle ball drop")
    pbWaitFrames(0.5)
    pbSEPlay("Battle recall")
    @sprites["ball"].visible = false
    @sprites["pokemon2"].visible = true
    pbWaitFrames(0.2)
    @pokemon2.play_cry
    pbWaitFrames(GameData::Species.cry_length(@pokemon2) + 0.1)
  end

  def pbEndScreen(need_fade_out = true)
    pbDisposeMessageWindow(@sprites["msgwindow"]) if @sprites["msgwindow"]
    pbFadeOutAndHide(@sprites) if need_fade_out
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
    newspecies = @pokemon2.check_evolution_on_trade(@pokemon)
    if newspecies
      evo = PokemonEvolutionScene.new
      evo.pbStartScreen(@pokemon2, newspecies)
      evo.pbEvolution(false)
      evo.pbEndScreen
    end
  end

  def pbTrade
    was_owned = $player.owned?(@pokemon2.species)
    $player.pokedex.register(@pokemon2)
    $player.pokedex.set_owned(@pokemon2.species)
    pbBGMStop
    @pokemon.play_cry
    speciesname1 = GameData::Species.get(@pokemon.species).name
    speciesname2 = GameData::Species.get(@pokemon2.species).name
    pbMessageDisplay(@sprites["msgwindow"],
                     _ISPRINTF("{1:s}\nID: {2:05d}   OT: {3:s}",
                               @pokemon.name, @pokemon.owner.public_id, @pokemon.owner.name) + "\\wtnp[0]") { pbUpdate }
    pbMessageWaitForInput(@sprites["msgwindow"], 50, true) { pbUpdate }
    pbPlayDecisionSE
    pbBGMPlay("Evolution")
    pbScene1
    pbMessageDisplay(@sprites["msgwindow"],
                     _INTL("For {1}'s {2},\n{3} sends {4}.", @trader1, speciesname1, @trader2, speciesname2) + "\1") { pbUpdate }
    pbMessageDisplay(@sprites["msgwindow"],
                     _INTL("{1} bids farewell to {2}.", @trader2, speciesname2)) { pbUpdate }
    pbScene2
    pbBGMStop
    pbMEPlay("Battle capture success")
    pbMessageDisplay(@sprites["msgwindow"],
                     _ISPRINTF("{1:s}\nID: {2:05d}   OT: {3:s}",
                               @pokemon2.name, @pokemon2.owner.public_id, @pokemon2.owner.name) + "\1") { pbUpdate }
    pbMessageDisplay(@sprites["msgwindow"],
                     _INTL("Take good care of {1}.", speciesname2)) { pbUpdate }
    # Show Pokédex entry for new species if it hasn't been owned before
    if Settings::SHOW_NEW_SPECIES_POKEDEX_ENTRY_MORE_OFTEN && !was_owned &&
       $player.has_pokedex && $player.pokedex.species_in_unlocked_dex?(@pokemon2.species)
      pbMessageDisplay(@sprites["msgwindow"],
                       _INTL("{1}'s data was added to the Pokédex.", speciesname2)) { pbUpdate }
      $player.pokedex.register_last_seen(@pokemon2)
      pbFadeOutIn do
        scene = PokemonPokedexInfo_Scene.new
        screen = PokemonPokedexInfoScreen.new(scene)
        screen.pbDexEntry(@pokemon2.species)
        pbEndScreen(false)
      end
    end
  end
end

#===============================================================================
#
#===============================================================================
def pbStartTrade(pokemonIndex, newpoke, nickname, trainerName, trainerGender = 0)
  $stats.trade_count += 1
  myPokemon = $player.party[pokemonIndex]
  yourPokemon = nil
  resetmoves = true
  if newpoke.is_a?(Pokemon)
    newpoke.owner = Pokemon::Owner.new_foreign(trainerName, trainerGender)
    yourPokemon = newpoke
    resetmoves = false
  else
    species_data = GameData::Species.try_get(newpoke)
    raise _INTL("Species {1} does not exist.", newpoke) if !species_data
    yourPokemon = Pokemon.new(species_data.id, myPokemon.level)
    yourPokemon.owner = Pokemon::Owner.new_foreign(trainerName, trainerGender)
  end
  yourPokemon.name          = nickname
  yourPokemon.obtain_method = 2   # traded
  yourPokemon.reset_moves if resetmoves
  yourPokemon.record_first_moves
  pbFadeOutInWithMusic do
    evo = PokemonTrade_Scene.new
    evo.pbStartScreen(myPokemon, yourPokemon, $player.name, trainerName)
    evo.pbTrade
    evo.pbEndScreen
  end
  $player.party[pokemonIndex] = yourPokemon
end
