def pbEmergencySave
  oldscene = $scene
  $scene = nil
  pbMessage(_INTL("The script is taking too long. The game will restart."))
  return if !$player
  if SaveData.exists?
    File.open(SaveData::FILE_PATH, "rb") do |r|
      File.open(SaveData::FILE_PATH + ".bak", "wb") do |w|
        loop do
          s = r.read(4096)
          break if !s
          w.write(s)
        end
      end
    end
  end
  if Game.save
    pbMessage("\\se[]" + _INTL("The game was saved.") + "\\me[GUI save game]\\wtnp[20]")
    pbMessage("\\se[]" + _INTL("The previous save file has been backed up.") + "\\wtnp[20]")
  else
    pbMessage("\\se[]" + _INTL("Save failed.") + "\\wtnp[30]")
  end
  $scene = oldscene
end

#===============================================================================
# Box with information about an adventure. It is shown when saving the game and
# when choosing to continue it.
#===============================================================================
class AdventureInfoSprite < BitmapSprite
  # Tiles wide and high.
  SIZE = [15, 10]

  def initialize(trainer, stats, viewport = nil)
    super(SIZE[0] * 16, SIZE[1] * 16, viewport)
    pbSetSystemFont(self.bitmap)
    totalsec = stats&.play_time.to_i || 0
    pbDrawTileFrame(self.bitmap, 0, 0, *SIZE)
    textpos = [
      [_INTL("PLAYER"), 1, 2], [pbCropText(self.bitmap, trainer.name, 116), 13.5, 2, :right],
      [_INTL("BADGES"), 1, 4], [trainer.badge_count.to_s, 13.5, 4, :right],
      [_INTL("TIME"), 1, 8],
      [sprintf("%d:%02d", totalsec / 3600, (totalsec / 60) % 60), 13.5, 8, :right]
    ]
    if trainer.has_pokedex
      textpos.push([_INTL("POKéDEX"), 1, 6], [trainer.pokedex.owned_count.to_s, 13.5, 6, :right])
    end
    pbDrawTileText(self.bitmap, textpos)
  end
end

#===============================================================================
#
#===============================================================================
class PokemonSave_Scene
  def pbStartScreen
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    @sprites["info"] = AdventureInfoSprite.new($player, $stats, @viewport)
    @sprites["info"].x = Graphics.width - @sprites["info"].bitmap.width
  end

  def pbEndScreen
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end
end

#===============================================================================
#
#===============================================================================
class PokemonSaveScreen
  def initialize(scene)
    @scene = scene
  end

  def pbDisplay(text, brief = false)
    @scene.pbDisplay(text, brief)
  end

  def pbDisplayPaused(text)
    @scene.pbDisplayPaused(text)
  end

  def pbConfirm(text)
    return @scene.pbConfirm(text)
  end

  def pbSaveScreen
    ret = false
    @scene.pbStartScreen
    if pbConfirmMessage(_INTL("Would you like to save the game?"))
      if SaveData.exists? && $game_temp.begun_new_game
        pbMessage(_INTL("WARNING!") + "\1")
        pbMessage(_INTL("There is a different game file that is already saved.") + "\1")
        pbMessage(_INTL("If you save now, the other file's adventure, including items and Pokémon, will be entirely lost.") + "\1")
        if !pbConfirmMessageSerious(_INTL("Are you sure you want to save now and overwrite the other save file?"))
          pbSEPlay("GUI save choice")
          @scene.pbEndScreen
          return false
        end
      end
      $game_temp.begun_new_game = false
      pbSEPlay("GUI save choice")
      if Game.save
        pbMessage("\\se[]" + _INTL("{1} saved the game.", $player.name) + "\\me[GUI save game]\\wtnp[20]")
        ret = true
      else
        pbMessage("\\se[]" + _INTL("Save failed.") + "\\wtnp[30]")
        ret = false
      end
    else
      pbSEPlay("GUI save choice")
    end
    @scene.pbEndScreen
    return ret
  end
end

#===============================================================================
#
#===============================================================================
def pbSaveScreen
  scene = PokemonSave_Scene.new
  screen = PokemonSaveScreen.new(scene)
  ret = screen.pbSaveScreen
  return ret
end
