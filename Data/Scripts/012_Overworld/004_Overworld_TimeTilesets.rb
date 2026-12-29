#===============================================================================
# Maps are drawn with different tilesets in the morning and at night, instead of
# tinting the screen.
# See Settings::MORNING_TILESETS and Settings::NIGHT_TILESETS.
#===============================================================================
def pbTimeOfDayTilesetID(tileset_id)
  return Settings::NIGHT_TILESETS[tileset_id] || tileset_id if PBDayNight.isNight?
  return Settings::MORNING_TILESETS[tileset_id] || tileset_id if PBDayNight.isMorning?
  return tileset_id
end

#===============================================================================
# The grass rustling animation has a different graphic at night.
#===============================================================================
def pbGrassRustleAnimationID
  id = Settings::GRASS_ANIMATION_ID
  return id if !PBDayNight.isNight? || !$data_animations || !$data_animations[id]
  night_id = $data_animations.index { |anim| anim && anim.animation_name == "ow_grass_night" }
  return night_id if night_id
  anim = Marshal.load(Marshal.dump($data_animations[id]))
  anim.id = $data_animations.length
  anim.animation_name = "ow_grass_night"
  $data_animations.push(anim)
  return anim.id
end
