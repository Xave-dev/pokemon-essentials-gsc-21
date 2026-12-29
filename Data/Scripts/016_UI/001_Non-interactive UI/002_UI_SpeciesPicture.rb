#===============================================================================
# Shows the picture of a species in the middle of the screen, e.g. when choosing
# the first Pokémon. Call it in an event with:
#      SpeciesIntro.new(:SPECIES).show
#===============================================================================
class SpeciesIntro
  def initialize(species, form = 0, gender = 0, shiny = false)
    @species = species
    @form    = form
    @gender  = gender
    @shiny   = shiny
  end

  def show
    viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    viewport.z = 99999
    frame = BitmapSprite.new(144, 144, viewport)
    frame.x = (Graphics.width - 144) / 2
    frame.y = 40
    pbDrawTileFrame(frame.bitmap, 0, 0, 9, 9)
    picture = PokemonSprite.new(viewport)
    picture.setOffset(PictureOrigin::CENTER)
    picture.setSpeciesBitmap(@species, @gender, @form, @shiny)
    picture.x = Graphics.width / 2
    picture.y = frame.y + 72
    Pokemon.play_cry(@species, @form)
    timer_start = System.uptime
    loop do
      Graphics.update
      Input.update
      pbUpdateSceneMap
      next if System.uptime - timer_start < 0.5
      break if Input.trigger?(Input::USE) || Input.trigger?(Input::BACK)
    end
    picture.dispose
    frame.dispose
    viewport.dispose
  end
end
