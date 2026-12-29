#===============================================================================
# Using a registered item
#===============================================================================
def pbUseKeyItem
  items = $bag.registered_items.map { |item| GameData::Item.get(item).id }
  items.delete_if { |item| !$bag.has?(item) }
  if items.empty?
    pbMessage(_INTL("An item in the Pack can be registered to this key for instant use."))
    return
  end
  item = items[0]
  if items.length > 1
    commands = items.map { |i| GameData::Item.get(i).name }
    commands.push(_INTL("CANCEL"))
    choice = pbShowCommands(nil, commands, -1)
    return if choice < 0 || choice >= items.length
    item = items[choice]
  end
  pbUseKeyItemInField(item) if ItemHandlers.triggerConfirmUseInField(item)
end
