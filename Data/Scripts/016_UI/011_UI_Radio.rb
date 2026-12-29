#===============================================================================
# Radio card of the Pokégear. UP and DOWN change the frequency.
#===============================================================================
class PokemonRadio_Scene
  include PokegearCard

  # [frequency, name, region (nil means any), effect]
  STATIONS = [
    [4.5,  _INTL("OAK's κΜ Talk"),    0, :oak],
    [7.5,  _INTL("POKéMON Music"),    0, :music],
    [18.5, _INTL("Let's All Sing!"),  1, :music],
    [20.0, _INTL("POKé FLUTE"),       1, :flute]
  ]
  MAX_FREQUENCY = 20.5
  # While this Global Switch is on, Team Rocket broadcasts on every station of the
  # first region.
  ROCKET_TAKEOVER_SWITCH = 59
  # X coordinate of the dial's knob for a frequency of 0.
  KNOB_X = 144

  def pbStartScene
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    pbAddPokegearBackground("radio")
    @sprites["knob"] = BitmapSprite.new(2, 48, @viewport)
    @sprites["knob"].bitmap.fill_rect(0, 0, 2, 48, TileDrawing::RED)
    @sprites["knob"].y = 24
    @region    = pbGetCurrentRegion(0)
    @frequency = $PokemonGlobal.radio_frequency || 0
    @station   = nil
    @map_music = $game_system.getPlayingBGM
    @keep_music = false
    pbTune
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbTune
    $PokemonGlobal.radio_frequency = @frequency
    @sprites["knob"].x = KNOB_X + (@frequency * 8).to_i
    station = STATIONS.find { |s| s[0] == @frequency && (!s[2] || s[2] == @region) }
    return if station == @station
    @station = station
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    @keep_music = false
    reset_encounter_rate
    if !station
      $game_system.bgm_fade(0.2)
      return
    end
    pbDrawTileText(overlay, [[station[1], 2, 9]])
    if @region == 0 && $game_switches[ROCKET_TAKEOVER_SWITCH]
      play_rocket_radio
      return
    end
    case station[3]
    when :oak   then play_oaks_talk
    when :music then play_music
    when :flute then play_flute
    end
  end

  def reset_encounter_rate
    return if !$PokemonMap
    $PokemonMap.lower_encounter_rate  = false
    $PokemonMap.higher_encounter_rate = false
  end

  # Mentions a species that can be found somewhere in the region.
  def play_oaks_talk
    pbBGMPlay("Prof Oaks Pokemon Talk")
    places = []
    GameData::Encounter.each_of_version($PokemonGlobal.encounter_version) do |enc_data|
      position = GameData::MapMetadata.try_get(enc_data.map)&.town_map_position
      places.push(enc_data) if position && position[0] == @region
    end
    return if places.empty?
    place = places.sample
    species = place.types.values.compact.sample.sample[1]
    pbDrawPokegearText(_INTL("OAK: {1} may be seen around {2}.",
                             GameData::Species.get(species).name, pbGetMapNameFromId(place.map)))
  end

  # The March makes wild Pokémon more common, and the Lullaby less common.
  def play_music
    @keep_music = true
    if pbGetTimeNow.wday.even?
      pbBGMPlay("Pokemon March")
      $PokemonMap.higher_encounter_rate = true if $PokemonMap
      pbDrawPokegearText(_INTL("Today, let's play the Pokémon March!"))
    else
      pbBGMPlay("Pokemon Lullaby")
      $PokemonMap.lower_encounter_rate = true if $PokemonMap
      pbDrawPokegearText(_INTL("Today, let's play the Pokémon Lullaby!"))
    end
  end

  def play_rocket_radio
    pbBGMPlay("Rocket Theme")
    pbDrawPokegearText(_INTL("...Ahem, we are TEAM ROCKET!"))
  end

  def play_flute
    @keep_music = true
    pbBGMPlay("Poke Flute Channel")
  end

  def pbScene
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if Input.repeat?(Input::UP) && @frequency < MAX_FREQUENCY
        @frequency += 0.5
        pbTune
      elsif Input.repeat?(Input::DOWN) && @frequency > 0
        @frequency -= 0.5
        pbTune
      end
      leaving, ret = pbPokegearInput
      return ret if leaving
    end
  end

  def pbEndScene
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
    return if @keep_music
    @map_music ? $game_system.bgm_play_internal(@map_music, 0) : $game_map.autoplayAsCue
  end
end
