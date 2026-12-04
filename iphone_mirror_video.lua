-- ============================================================
--  iPhone 镜像 · 刷短视频增强（Hammerspoon 脚本）
--  只在「iPhone 镜像」窗口处于前台时生效：
--    ↓  或 鼠标后退侧键   → 下一个视频
--    ↑  或 鼠标前进侧键   → 上一个视频
--    短按 → / ←          → 快进 / 后退 5 秒
--    按住 →              → 2 倍速快进，松开恢复
--    按住 ←              → 连续后退
--    空格                 → 暂停 / 播放
--    F                    → 全屏 / 取消全屏（右下角按钮）
--    Ctrl + Option + M    → 临时开/关本脚本（在 iPhone 里打字时用）
--  原理：发送一串均匀的像素级滚动（实测 iPhone 镜像对这种最稳定），
--  一次按键 = 恰好一次翻页。
-- ============================================================

local MIRROR_BUNDLE = "com.apple.ScreenContinuity"

local cfg = {
  stepPixels   = 40,     -- 每个滚动事件的像素
  steps        = 20,     -- 事件个数（总距离 = 40 x 20 = 800，实测正好翻一页）
  stepInterval = 0.015,  -- 事件间隔（秒）
  nextDirection = -1,    -- 若 ↓ 变成了上一个，改成 1
  cooldown     = 0.45,   -- 两次切换的最短间隔，防止连跳
  seekSeconds  = 5,      -- 短按 ← / → 跳转的秒数
  episodeSecs  = 38,     -- 估计的每集时长（脚本读不到真实时长）；跳得太多→调大，太少→调小
  barY         = 0.876,  -- 进度条在窗口中的高度比例（实测）
  barLeft      = 0.04, barRight = 0.92,
  longPress    = 0.3,    -- 按住超过这么久算长按（秒）
  btnNext      = 3,      -- MX Master 后退键
  btnPrev      = 4,      -- MX Master 前进键
}

local ev, types, props = hs.eventtap.event, hs.eventtap.event.types, hs.eventtap.event.properties
local KEY = hs.keycodes.map
local enabled = true

local function mirrorIsFront()
  local app = hs.application.frontmostApplication()
  return app ~= nil and app:bundleID() == MIRROR_BUNDLE
end

local function mirrorFrame()
  local app = hs.application.get(MIRROR_BUNDLE)
  local win = app and (app:focusedWindow() or app:mainWindow())
  return win and win:frame() or nil
end

local function inside(p, f)
  return p.x > f.x and p.x < f.x + f.w and p.y > f.y and p.y < f.y + f.h
end

local function pointerIntoWindow()
  local f = mirrorFrame()
  if not f then return nil, nil end
  local cur = hs.mouse.absolutePosition()
  if inside(cur, f) then return cur, nil end
  local c = { x = f.x + f.w / 2, y = f.y + f.h * 0.55 }
  hs.mouse.absolutePosition(c)
  return c, cur
end

-- ---------- 切换视频 ----------
local busy, lastSwipe = false, 0

local function swipe(dir)          -- dir: 1 = 下一个, -1 = 上一个
  local now = hs.timer.secondsSinceEpoch()
  if busy or now - lastSwipe < cfg.cooldown then return end
  local pos, restore = pointerIntoWindow()
  if not pos then return end
  busy, lastSwipe = true, now
  local dy = cfg.stepPixels * cfg.nextDirection * dir
  local i = 0
  local function step()
    i = i + 1
    ev.newScrollEvent({ 0, dy }, {}, "pixel"):post()
    if i < cfg.steps then
      hs.timer.doAfter(cfg.stepInterval, step)
    else
      hs.timer.doAfter(0.05, function()
        if restore then hs.mouse.absolutePosition(restore) end
        busy = false
      end)
    end
  end
  step()
end

-- ---------- 长按（倍速快进） ----------
local holding, holdRestore = false, nil

local function holdStart()   -- 红果：长按屏幕右侧 = 2 倍速（长按中间会弹出分享菜单）
  if holding then return end
  local f = mirrorFrame()
  if not f then return end
  local pos = { x = f.x + f.w * 0.85, y = f.y + f.h * 0.5 }
  holding, holdRestore = true, hs.mouse.absolutePosition()
  hs.mouse.absolutePosition(pos)
  ev.newMouseEvent(types.leftMouseDown, pos):post()
end

local function holdEnd()
  if not holding then return end
  holding = false
  ev.newMouseEvent(types.leftMouseUp, hs.mouse.absolutePosition()):post()
  if holdRestore then hs.mouse.absolutePosition(holdRestore) end
  holdRestore = nil
end

-- ---------- 快进 / 后退 N 秒：在进度条上拖一小段 ----------
local seeking = false
local function seek(dir)            -- dir: 1 = 快进, -1 = 后退
  if seeking then return end
  local f = mirrorFrame()
  if not f then return end
  seeking = true
  local barW = f.w * (cfg.barRight - cfg.barLeft)
  local dist = barW * cfg.seekSeconds / cfg.episodeSecs * dir
  local start = { x = f.x + f.w * 0.5, y = f.y + f.h * cfg.barY }
  local saved = hs.mouse.absolutePosition()
  hs.mouse.absolutePosition(start)
  ev.newMouseEvent(types.leftMouseDown, start):post()
  local steps, i = 6, 0
  local function step()
    i = i + 1
    local p = { x = start.x + dist * i / steps, y = start.y }
    hs.mouse.absolutePosition(p)
    ev.newMouseEvent(types.leftMouseDragged, p):post()
    if i < steps then
      hs.timer.doAfter(0.03, step)
    else
      hs.timer.doAfter(0.12, function()
        ev.newMouseEvent(types.leftMouseUp, p):post()
        hs.timer.doAfter(0.05, function()
          hs.mouse.absolutePosition(saved)
          seeking = false
        end)
      end)
    end
  end
  hs.timer.doAfter(0.12, step)
end

-- ---------- 暂停 / 播放：单击视频中部 ----------
local function togglePlay()
  local f = mirrorFrame()
  if not f then return end
  local pos = { x = f.x + f.w * 0.5, y = f.y + f.h * 0.45 }
  local saved = hs.mouse.absolutePosition()
  hs.mouse.absolutePosition(pos)
  ev.newMouseEvent(types.leftMouseDown, pos):post()
  hs.timer.doAfter(0.05, function()
    ev.newMouseEvent(types.leftMouseUp, pos):post()
    hs.timer.doAfter(0.05, function() hs.mouse.absolutePosition(saved) end)
  end)
end

-- ---------- 全屏 / 取消全屏：点右下角按钮 ----------
local function toggleFullscreen()
  local f = mirrorFrame()
  if not f then return end
  local pos = { x = f.x + f.w * 0.862, y = f.y + f.h * 0.912 }
  local saved = hs.mouse.absolutePosition()
  hs.mouse.absolutePosition(pos)
  ev.newMouseEvent(types.leftMouseDown, pos):post()
  hs.timer.doAfter(0.05, function()
    ev.newMouseEvent(types.leftMouseUp, pos):post()
    hs.timer.doAfter(0.05, function() hs.mouse.absolutePosition(saved) end)
  end)
end

-- ---------- 拦截按键与侧键 ----------
local rightTimer, rightLong, leftTimer, leftLong, leftRepeat = nil, false, nil, false, nil
mirrorVideoTap = hs.eventtap.new(
  { types.keyDown, types.keyUp, types.otherMouseDown, types.otherMouseUp },
  function(e)
    if not enabled or not mirrorIsFront() then return false end
    local t = e:getType()
    if t == types.keyDown or t == types.keyUp then
      local fl = e:getFlags()
      if fl.cmd or fl.alt or fl.ctrl or fl.shift then return false end
      local code, down = e:getKeyCode(), (t == types.keyDown)
      local rep = e:getProperty(props.keyboardEventAutorepeat) ~= 0
      if code == KEY.down then
        if down and not rep then swipe(1) end
        return true
      elseif code == KEY.up then
        if down and not rep then swipe(-1) end
        return true
      elseif code == KEY.f then
        if down and not rep then toggleFullscreen() end
        return true
      elseif code == KEY.space then
        if down and not rep then togglePlay() end
        return true
      elseif code == KEY.right then   -- 短按：快进 N 秒；长按：2 倍速
        if down then
          if not rep and not rightTimer then
            rightLong = false
            rightTimer = hs.timer.doAfter(cfg.longPress, function()
              rightLong = true
              holdStart()
            end)
          end
        else
          if rightTimer then rightTimer:stop(); rightTimer = nil end
          if rightLong then holdEnd() else seek(1) end
          rightLong = false
        end
        return true
      elseif code == KEY.left then    -- 短按：后退 N 秒；长按：连续后退
        if down then
          if not rep and not leftTimer then
            leftLong = false
            leftTimer = hs.timer.doAfter(cfg.longPress, function()
              leftLong = true
              seek(-1)
              leftRepeat = hs.timer.doEvery(0.6, function() seek(-1) end)
            end)
          end
        else
          if leftTimer then leftTimer:stop(); leftTimer = nil end
          if leftRepeat then leftRepeat:stop(); leftRepeat = nil end
          if not leftLong then seek(-1) end
          leftLong = false
        end
        return true
      end
      return false
    end
    local btn = e:getProperty(props.mouseEventButtonNumber)
    if btn == cfg.btnNext or btn == cfg.btnPrev then
      if t == types.otherMouseDown then swipe(btn == cfg.btnNext and 1 or -1) end
      return true
    end
    return false
  end
)
mirrorVideoTap:start()

mirrorVideoWatchdog = hs.timer.doEvery(5, function()
  if not mirrorVideoTap:isEnabled() then mirrorVideoTap:start() end
end)

hs.hotkey.bind({ "ctrl", "alt" }, "M", function()
  enabled = not enabled
  holdEnd()
  hs.alert.show(enabled and "iPhone 镜像快捷键：开" or "iPhone 镜像快捷键：关")
end)
