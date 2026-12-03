-- Personal input overrides.

hl.config({
  input = {
    touchpad = {
      natural_scroll = true,
    },
  },
})

-- Three-finger horizontal swipe switches workspaces.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Logitech MX Master (epic-mouse-v1) is slower than the global default.
hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })
