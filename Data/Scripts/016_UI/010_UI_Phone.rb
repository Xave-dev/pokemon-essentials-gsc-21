#===============================================================================
# Phone card of the Pokégear
#===============================================================================
class PokemonPhone_Scene
  include PokegearCard

  VISIBLE_CONTACTS = 4

  def pbStartScene
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @sprites = {}
    pbAddPokegearBackground("phone")
    if Phone::Call.can_make?
      @sprites["signal"] = IconSprite.new(288, 32, @viewport)
      @sprites["signal"].setBitmap("Graphics/UI/Pokegear/signal")
    end
    @index = 0
    @top   = 0
    pbRefreshList
  end

  def pbRefreshList
    @contacts = $PokemonGlobal.phone.contacts.find_all { |contact| contact.visible? }
    @index = [[@index, @contacts.length - 1].min, 0].max
    pbRefreshScreen
  end

  def pbRefreshScreen
    @top = @index if @index < @top
    @top = @index - VISIBLE_CONTACTS + 1 if @index >= @top + VISIBLE_CONTACTS
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    textpos = []
    VISIBLE_CONTACTS.times do |i|
      contact = @contacts[@top + i]
      name = (contact) ? pbCropText(overlay, contact.display_name, 268) : "----------"
      textpos.push([name, 2, 4 + (i * 2)])
    end
    textpos.push(["→", 1, 4 + ((@index - @top) * 2)])
    textpos.push(["↓", 18, 11]) if @top + VISIBLE_CONTACTS < @contacts.length
    pbDrawTileText(overlay, textpos)
    pbDrawPokegearText(_INTL("Whom do you want to call?"))
  end

  # Returns a contact, or :previous, :next or nil if the card is being left.
  def pbChooseContact
    loop do
      Graphics.update
      Input.update
      pbUpdate
      if Input.repeat?(Input::UP) && @index > 0
        pbPlayCursorSE
        @index -= 1
        pbRefreshScreen
      elsif Input.repeat?(Input::DOWN) && @index < @contacts.length - 1
        pbPlayCursorSE
        @index += 1
        pbRefreshScreen
      elsif Input.trigger?(Input::USE) && @contacts[@index]
        pbPlayDecisionSE
        return @contacts[@index]
      end
      leaving, ret = pbPokegearInput
      return ret if leaving
    end
  end

  def pbEndScene
    pbDisposeSpriteHash(@sprites)
    @viewport.dispose
  end

  def pbUpdate
    pbUpdateSpriteHash(@sprites)
  end
end

#===============================================================================
#
#===============================================================================
class PokemonPhoneScreen
  def initialize(scene)
    @scene = scene
  end

  def pbStartScreen
    @scene.pbStartScene
    ret = nil
    loop do
      contact = @scene.pbChooseContact
      if !contact || contact.is_a?(Symbol)
        ret = contact
        break
      end
      commands = [_INTL("CALL")]
      commands.push(_INTL("DELETE")) if contact.can_hide?
      commands.push(_INTL("CANCEL"))
      case pbShowCommands(nil, commands, -1)
      when 0   # Call
        Phone::Call.make_outgoing(contact)
      when 1   # Delete
        next if !contact.can_hide?
        next if !pbConfirmMessage(_INTL("Delete this stored phone number?"))
        contact.visible = false
        $PokemonGlobal.phone.sort_contacts
        @scene.pbRefreshList
      end
    end
    @scene.pbEndScene
    return ret
  end
end
