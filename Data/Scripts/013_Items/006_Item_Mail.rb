#===============================================================================
# Data structure representing mail that the Pokémon can hold
#===============================================================================
class Mail
  attr_accessor :item, :message, :sender, :poke1, :poke2, :poke3

  def initialize(item, message, sender, poke1 = nil, poke2 = nil, poke3 = nil)
    @item    = GameData::Item.get(item).id   # Item represented by this mail
    @message = message   # Message text
    @sender  = sender    # Name of the message's sender
    @poke1   = poke1     # [species,gender,shininess,form,shadowness,is egg]
    @poke2   = poke2
    @poke3   = poke3
  end
end

#===============================================================================
#
#===============================================================================
def pbMoveToMailbox(pokemon)
  $PokemonGlobal.mailbox = [] if !$PokemonGlobal.mailbox
  return false if $PokemonGlobal.mailbox.length >= 10
  return false if !pokemon.mail
  $PokemonGlobal.mailbox.push(pokemon.mail)
  pokemon.mail = nil
  return true
end

def pbStoreMail(pkmn, item, message, poke1 = nil, poke2 = nil, poke3 = nil)
  raise _INTL("Pokémon already has mail") if pkmn.mail
  pkmn.mail = Mail.new(item, message, $player.name, poke1, poke2, poke3)
end

def pbDisplayMail(mail, _bearer = nil)
  sprites = {}
  viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
  viewport.z = 99999
  addBackgroundOrColoredPlane(sprites, "background", "bg", TileDrawing::WHITE, viewport)
  sprites["overlay"] = BitmapSprite.new(Graphics.width, Graphics.height, viewport)
  overlay = sprites["overlay"].bitmap
  pbSetSystemFont(overlay)
  pbDrawTileFrame(overlay, 0, 0, 20, 18)
  if !nil_or_empty?(mail.message)
    lines = pbSplitTextIntoLines(overlay, mail.message, 288)
    spacing = (lines.length <= 6) ? 2 : 1
    pbDrawTileText(overlay, lines[0, 12].each_with_index.map { |line, i| [line, 1, 2 + (i * spacing)] })
  end
  pbDrawTileText(overlay, [[mail.sender, 18, 15, :right]]) if !nil_or_empty?(mail.sender)
  if GameData::Item.get(mail.item).is_icon_mail?
    [mail.poke1, mail.poke2, mail.poke3].compact.each_with_index do |poke, i|
      filename = GameData::Species.icon_filename(poke[0], poke[3], poke[1], poke[2], poke[4], poke[5])
      sprites["bearer#{i}"] = IconSprite.new(24 + (i * 40), 232, viewport)
      sprites["bearer#{i}"].setBitmap(filename)
      sprites["bearer#{i}"].src_rect.set(0, 0, 32, 32)
    end
  end
  pbFadeInAndShow(sprites)
  loop do
    Graphics.update
    Input.update
    pbUpdateSpriteHash(sprites)
    break if Input.trigger?(Input::BACK) || Input.trigger?(Input::USE)
  end
  pbFadeOutAndHide(sprites)
  pbDisposeSpriteHash(sprites)
  viewport.dispose
end

def pbWriteMail(item, pkmn, pkmnid, scene)
  message = ""
  loop do
    message = pbMessageFreeText(_INTL("Please enter a message (max. 250 characters)."),
                                "", false, 250, Graphics.width) { scene.pbUpdate }
    if message != ""
      # Store mail if a message was written
      poke1 = poke2 = nil
      if $player.party[pkmnid + 2]
        p = $player.party[pkmnid + 2]
        poke1 = [p.species, p.gender, p.shiny?, p.form, p.shadowPokemon?]
        poke1.push(true) if p.egg?
      end
      if $player.party[pkmnid + 1]
        p = $player.party[pkmnid + 1]
        poke2 = [p.species, p.gender, p.shiny?, p.form, p.shadowPokemon?]
        poke2.push(true) if p.egg?
      end
      poke3 = [pkmn.species, pkmn.gender, pkmn.shiny?, pkmn.form, pkmn.shadowPokemon?]
      poke3.push(true) if pkmn.egg?
      pbStoreMail(pkmn, item, message, poke1, poke2, poke3)
      return true
    end
    return false if scene.pbConfirm(_INTL("Stop giving the Pokémon Mail?"))
  end
end
