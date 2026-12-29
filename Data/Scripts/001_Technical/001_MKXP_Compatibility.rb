# Using mkxp-z v2.4.2/c9378cf - built 2023-07-07
# https://github.com/mkxp-z/mkxp-z/actions/runs/5482601942
$VERBOSE = nil
# Debug Mode is always on while the RPG Maker XP project file is in the game's
# folder, even if the game wasn't started from RPG Maker XP. Delete Game.rxproj
# from the version of the game that you release to players.
if !$DEBUG && File.file?("Game.rxproj")
  $DEBUG = true
  $show_intro = true   # Only playtesting from RPG Maker XP skips the title screen
  $stdout = File.open(File::NULL, "w")   # There is no console window to write to
end
Font.default_shadow = false if Font.respond_to?(:default_shadow)
Encoding.default_internal = Encoding::UTF_8
Encoding.default_external = Encoding::UTF_8

def pbSetWindowText(string)
  System.set_window_title(string || System.game_title)
end

class Bitmap
  attr_accessor :text_offset_y

  alias mkxp_draw_text draw_text unless method_defined?(:mkxp_draw_text)

  def draw_text(x, y, width, height = nil, text = "", align = 0)
    if x.is_a?(Rect)
      x.y -= (@text_offset_y || 0)
      # rect, string & alignment
      mkxp_draw_text(x, y, width)
    else
      y -= (@text_offset_y || 0)
      height = text_size(text).height
      mkxp_draw_text(x, y, width, height, text, align)
    end
  end
end

#===============================================================================
# Full screen
#-------------------------------------------------------------------------------
# On Windows, mkxp-z's own full screen mode can leave the screen black with some
# graphics cards. A borderless window that covers the whole screen is used there
# instead, which never changes the screen's mode.
#===============================================================================
module BorderlessWindow
  GWL_STYLE        = -16
  WS_POPUP         = 0x80000000
  WS_CAPTION       = 0x00C00000
  WS_SYSMENU       = 0x00080000
  WS_THICKFRAME    = 0x00040000
  WS_MINIMIZEBOX   = 0x00020000
  WS_MAXIMIZEBOX   = 0x00010000
  WINDOWED_STYLES  = WS_CAPTION | WS_SYSMENU | WS_THICKFRAME | WS_MINIMIZEBOX | WS_MAXIMIZEBOX
  SWP_NOZORDER     = 0x0004
  SWP_FRAMECHANGED = 0x0020
  SW_RESTORE       = 9
  MONITOR_NEAREST  = 2

  @functions = {}

  module_function

  def available?
    return System.is_really_windows?
  end

  def call(dll, name, params, *args)
    @functions[name] ||= Win32API.new(dll, name, params, "l")
    return @functions[name].call(*args)
  end

  # Returns the handle of the game's window, or nil if it can't be found.
  def handle
    return @handle if @handle
    this_process = call("kernel32", "GetCurrentProcessId", "") & 0xFFFFFFFF
    hwnd = 0
    loop do
      hwnd = call("user32", "FindWindowExA", "llpp", 0, hwnd, "SDL_app", nil)
      return nil if hwnd == 0
      process = [0].pack("L")
      call("user32", "GetWindowThreadProcessId", "lp", hwnd, process)
      next if process.unpack1("L") != this_process
      @handle = hwnd
      return @handle
    end
  end

  def style
    return call("user32", "GetWindowLongA", "li", handle, GWL_STYLE) & 0xFFFFFFFF
  end

  def style=(value)
    call("user32", "SetWindowLongA", "lii", handle, GWL_STYLE, value)
  end

  def active?
    return available? && !handle.nil? && (style & WS_CAPTION) != WS_CAPTION
  end

  # Returns [left, top, right, bottom] of the screen the window is in, or of the
  # part of it that isn't covered by the taskbar.
  def screen_rect(work_area = false)
    monitor = call("user32", "MonitorFromWindow", "li", handle, MONITOR_NEAREST)
    info = [40].pack("L") + ("\0" * 36)
    return nil if call("user32", "GetMonitorInfoA", "lp", monitor, info) & 0xFFFFFFFF == 0
    return info.unpack("Ll8")[(work_area) ? 5 : 1, 4]
  end

  # Turns the window into a borderless one that covers the screen. Returns
  # whether it could be done.
  def cover_screen
    return false if !available? || !handle
    left, top, right, bottom = screen_rect
    return false if !left
    if !active?
      call("user32", "ShowWindow", "li", handle, SW_RESTORE)   # In case it is maximized
      self.style = (style & ~WINDOWED_STYLES) | WS_POPUP
    end
    # The window is 1 pixel taller than the screen on purpose. If it had exactly
    # the same size, graphics cards could treat it as a full screen program.
    call("user32", "SetWindowPos", "lliiiii", handle, 0,
         left, top, right - left, bottom - top + 1, SWP_FRAMECHANGED)
    @covering_screen = true
    return true
  end

  # Turns the window into a normal one whose contents have the given size, in the
  # middle of the screen. Returns whether it could be done.
  def show_window(width, height)
    return false if !available? || !handle
    left, top, right, bottom = screen_rect(true)
    return false if !left
    if active?
      self.style = (style & ~WS_POPUP) | WINDOWED_STYLES
    else
      call("user32", "ShowWindow", "li", handle, SW_RESTORE)
    end
    rect = [0, 0, width, height].pack("l4")
    call("user32", "AdjustWindowRect", "pii", rect, style, 0)
    rect = rect.unpack("l4")
    full_width = rect[2] - rect[0]
    full_height = rect[3] - rect[1]
    call("user32", "SetWindowPos", "lliiiii", handle, 0,
         left + [(right - left - full_width) / 2, 0].max,
         top + [(bottom - top - full_height) / 2, 0].max,
         full_width, full_height, SWP_NOZORDER | SWP_FRAMECHANGED)
    @covering_screen = false
    return true
  end

  # Whether the window was last made borderless. It can have a border again even
  # so, because mkxp-z adds it when it leaves its own full screen mode.
  def covering_screen?
    return @covering_screen || false
  end
end

module Graphics
  class << self
    alias update_BorderlessWindow update unless method_defined?(:update_BorderlessWindow)

    # Pressing Alt+Enter makes mkxp-z use its own full screen mode. This changes
    # it to a borderless window.
    def update
      update_BorderlessWindow
      return if !fullscreen || !BorderlessWindow.available?
      self.fullscreen = false
      pbWaitForWindowedMode
      if BorderlessWindow.covering_screen?
        pbSetResizeFactor([($PokemonSystem&.screensize || 1), 3].min)
      else
        pbSetFullScreen
      end
    end
  end
end

def pbWaitForWindowedMode
  100.times do
    break if !Graphics.fullscreen
    sleep(0.01)
  end
end

def pbSetFullScreen
  if BorderlessWindow.available?
    return if BorderlessWindow.cover_screen
    # Couldn't do it, so use the largest window that fits in the screen
    scale = [(Graphics.display_width - 16) / Settings::SCREEN_WIDTH.to_f,
             (Graphics.display_height - 96) / Settings::SCREEN_HEIGHT.to_f].min
    Graphics.scale = (scale * 2).floor / 2.0
    Graphics.center
  elsif !Graphics.fullscreen
    Graphics.fullscreen = true
  end
end

def pbSetResizeFactor(factor)
  if !$ResizeInitialized
    Graphics.resize_screen(Settings::SCREEN_WIDTH, Settings::SCREEN_HEIGHT)
    $ResizeInitialized = true
  end
  if factor < 0 || factor == 4
    pbSetFullScreen
  else
    scale = (factor + 1) * 0.5
    return if BorderlessWindow.show_window((Graphics.width * scale).to_i, (Graphics.height * scale).to_i)
    Graphics.fullscreen = false if Graphics.fullscreen
    Graphics.scale = scale
    Graphics.center
  end
end

if System::VERSION != Essentials::MKXPZ_VERSION
  printf(sprintf("\e[1;33mWARNING: mkxp-z version %s detected, but this version of Pokémon Essentials was designed for mkxp-z version %s.\e[0m\r\n",
                 System::VERSION, Essentials::MKXPZ_VERSION))
  printf("\e[1;33mWARNING: Pokémon Essentials may not work properly.\e[0m\r\n")
end
