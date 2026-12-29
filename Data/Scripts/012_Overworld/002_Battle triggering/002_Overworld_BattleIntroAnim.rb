#===============================================================================
# Registers special battle transition animations which may be used instead of
# the default ones. There are examples below of how to register them.
#
# The register call has 4 arguments:
#    1) The name of the animation. Typically unused, but helps to identify the
#       registration code for a particular animation if necessary.
#    2) The animation's priority. If multiple special animations could trigger
#       for the same battle, the one with the highest priority number is used.
#    3) A condition proc which decides whether the animation should trigger.
#    4) The animation itself. Could be a bunch of code, or a call to, say,
#       pbCommonEvent(20) or something else. By the end of the animation, the
#       screen should be black.
# Note that you can get an image of the current game screen with
# Graphics.snap_to_bitmap.
#===============================================================================
module SpecialBattleIntroAnimations
  # [name, priority number, "trigger if" proc, animation proc]
  @@anims = []

  def self.register(name, priority, condition, hash)
    @@anims.push([name, priority, condition, hash])
  end

  def self.remove(name)
    @@anims.delete_if { |anim| anim[0] == name }
  end

  def self.each
    ret = @@anims.sort { |a, b| b[1] <=> a[1] }
    ret.each { |anim| yield anim[0], anim[1], anim[2], anim[3] }
  end

  def self.has?(name)
    return @@anims.any? { |anim| anim[0] == name }
  end

  def self.get(name)
    @@anims.each { |anim| return anim if anim[0] == name }
    return nil
  end
end

#===============================================================================
# Battle intro animation
#===============================================================================
class Game_Temp
  attr_accessor :transition_animation_data
end

def pbSceneStandby
  $scene.disposeSpritesets if $scene.is_a?(Scene_Map)
  RPG::Cache.clear
  Graphics.frame_reset
  yield
  $scene.createSpritesets if $scene.is_a?(Scene_Map)
end

def pbBattleAnimation(bgm = nil, battletype = 0, foe = nil)
  $game_temp.in_battle = true
  viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
  viewport.z = 99999
  # Set up audio
  playingBGS = nil
  playingBGM = nil
  if $game_system.is_a?(Game_System)
    playingBGS = $game_system.getPlayingBGS
    playingBGM = $game_system.getPlayingBGM
    $game_system.bgm_pause
    $game_system.bgs_pause
    if $game_temp.memorized_bgm
      playingBGM = $game_temp.memorized_bgm
      $game_system.bgm_position = $game_temp.memorized_bgm_position
    end
  end
  # Play battle music
  bgm = pbGetWildBattleBGM([]) if !bgm
  pbBGMPlay(bgm)
  # Determine location of battle
  location = 0   # 0=outside, 1=inside, 2=cave, 3=water
  if $PokemonGlobal.surfing || $PokemonGlobal.diving
    location = 3
  elsif $game_temp.encounter_type &&
        GameData::EncounterType.get($game_temp.encounter_type).type == :fishing
    location = 3
  elsif $PokemonEncounters.has_cave_encounters?
    location = 2
  elsif !$game_map.metadata&.outdoor_map
    location = 1
  end
  # Check for custom battle intro animations
  handled = false
  SpecialBattleIntroAnimations.each do |name, priority, condition, animation|
    next if !condition.call(battletype, foe, location)
    animation.call(viewport, battletype, foe, location)
    handled = true
    break
  end
  # Default battle intro animation
  if !handled
    # Determine which animation is played
    anim = "Circle"
    case battletype
      when 0, 2    # Wild, double wild
        if foe && $player.first_able_pokemon.level + 3 < foe[0].level
          # Box Out for dungeon maps, Fading otherwise
          anim = (location == 2 ? "BoxOut" : "Fading")
        else
          # Distortion for dungeon maps, Circle otherwise
          anim = (location == 2 ? "Distortion" : "Circle")
        end
      when 1, 3    # Trainer, double trainer
        anim = "Circle"
    end
    pbBattleAnimationCore(anim, viewport, location, 3, battletype)
  end
  pbPushFade
  # Yield to the battle scene
  yield if block_given?
  # After the battle
  pbPopFade
  if $game_system.is_a?(Game_System)
    $game_system.bgm_resume(playingBGM)
    $game_system.bgs_resume(playingBGS)
  end
  $game_temp.memorized_bgm            = nil
  $game_temp.memorized_bgm_position   = 0
  $PokemonGlobal.nextBattleBGM        = nil
  $PokemonGlobal.nextBattleVictoryBGM = nil
  $PokemonGlobal.nextBattleCaptureME  = nil
  $PokemonGlobal.nextBattleBack       = nil
  $PokemonEncounters.reset_step_count
  # Fade back to the overworld in 0.4 seconds
  viewport.color = Color.black
  timer_start = System.uptime
  loop do
    Graphics.update
    Input.update
    pbUpdateSceneMap
    viewport.color.alpha = 255 * (1 - ((System.uptime - timer_start) / 0.4))
    break if viewport.color.alpha <= 0
  end
  viewport.dispose
  $game_temp.in_battle = false
end

def pbBattleAnimationCore(anim, viewport, location, num_flashes = 3, battle_type = 0)
  # GSC Trainer Battle's Pokeball Graphic
  if battle_type == 1 || battle_type == 3
    ball_sprite = Sprite.new(viewport)
    ball_sprite.bitmap = RPG::Cache.transition("pokeball")
    ball_sprite.x = Graphics.width/2 - ball_sprite.bitmap.width/2
    ball_sprite.y = Graphics.height/2 - ball_sprite.bitmap.height/2
    ball_sprite.z = 1
    ball_sprite.visible = true
  end
  # Initial screen flashing
  if num_flashes > 0
    if battle_type == 1 || battle_type == 3
      viewport.color = Color.new(240, 96, 72)   # Fade to reddish color a few times
    else
      c = (location == 2 || PBDayNight.isNight?) ? 0 : 248   # Dark = black, light = white
      viewport.color = Color.new(c, c, c)   # Fade to black/white a few times
    end
    half_flash_time = 0.2  # seconds
    num_flashes.times do   # 3 flashes
      fade_out = false
      timer_start = System.uptime
      loop do
        if fade_out
          viewport.color.alpha = lerp(248, 0, half_flash_time, timer_start, System.uptime)
        else
          viewport.color.alpha = lerp(0, 248, half_flash_time, timer_start, System.uptime)
        end
        Graphics.update
        pbUpdateSceneMap
        break if fade_out && viewport.color.alpha <= 0
        if !fade_out && viewport.color.alpha >= 248
          fade_out = true
          timer_start = System.uptime
        end
      end
    end
  end
  # Take screenshot of game, for use in some animations
  $game_temp.background_bitmap&.dispose
  $game_temp.background_bitmap = Graphics.snap_to_bitmap
  # Play main animation
  Graphics.freeze
  viewport.color = Color.black   # Ensure screen is black
  Graphics.transition(25, "Graphics/Transitions/" + anim)
  # Slight pause after animation before starting up the battle scene
  pbWait(0.1)
end
