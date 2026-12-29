#===============================================================================
# Trainer Card
# Its pages show the play time and the Gym Badges.
#===============================================================================
class PokemonTrainerCard_Scene
  # Tile coordinates of each Badge.
  BADGE_POSITIONS = [[2, 11], [6, 11], [10, 11], [14, 11], [6, 14], [2, 14], [10, 14], [14, 14]]

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end

  def pbStartScene
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @page = 1
    @sprites = {}
    @sprites["card"] = IconSprite.new(0, 0, @viewport)
    @sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, @viewport)
    pbSetSystemFont(@sprites["overlay"].bitmap)
    drawPage
    pbFadeInAndShow(@sprites) { pbUpdate }
  end

  def drawPage
    filename = "Graphics/UI/Trainer Card/card_#{@page}"
    filename += "_f" if $player.female? && pbResolveBitmap(filename + "_f")
    @sprites["card"].setBitmap(filename)
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    pbDrawTileText(overlay, [
      [_INTL("NAME/"), 2, 2],
      [$player.name, 7, 2],
      [sprintf("%05d", $player.public_ID), 5, 4],
      [_INTL("MONEY"), 2, 6],
      [_INTL("${1}", $player.money), 13.75, 6, :right]
    ])
    (@page == 1) ? drawStatus : drawBadges
  end

  def drawStatus
    totalsec = $stats.play_time.to_i
    textpos = []
    if $player.has_pokedex
      textpos.push([_INTL("POKéDEX"), 2, 10])
      textpos.push([$player.pokedex.owned_count.to_s, 18, 10, :right])
    end
    textpos.push([_INTL("PLAY TIME"), 2, 12])
    textpos.push([sprintf("%d:%02d", totalsec / 3600, (totalsec / 60) % 60), 18, 12, :right])
    textpos.push([_INTL("BADGES→"), 18.5, 15, :right])
    pbDrawTileText(@sprites["overlay"].bitmap, textpos)
  end

  def drawBadges
    region = pbGetCurrentRegion(0)
    imagepos = []
    BADGE_POSITIONS.each_with_index do |pos, i|
      next if !$player.badges[i + (region * 8)]
      imagepos.push(["Graphics/UI/Trainer Card/badges", pos[0] * 16, pos[1] * 16, i * 32, 0, 32, 32])
    end
    pbDrawImagePositions(@sprites["overlay"].bitmap, imagepos)
  end

  def pbTrainerCard
    pbSEPlay("GUI trainer card open")
    loop do
      Graphics.update
      Input.update
      pbUpdate
      old_page = @page
      if Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        if @page == 2
          pbPlayCloseMenuSE
          break
        end
        @page = 2
      elsif Input.trigger?(Input::RIGHT)
        @page = 2
      elsif Input.trigger?(Input::LEFT)
        @page = 1
      end
      drawPage if @page != old_page
    end
  end

  def pbEndScene
    pbFadeOutAndHide(@sprites) { pbUpdate }
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end
end

#===============================================================================
#
#===============================================================================
class PokemonTrainerCardScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen
    @scene.pbStartScene
    @scene.pbTrainerCard
    @scene.pbEndScene
  end
end
