return function(mod)
  -- Gold Universal Fly v1.1.3
  -- v1.0.3 travel/progression logic is preserved.
  -- Destination selection now uses the game's Pokegear town-map screen.

  local FieldMoves = require("src.world.gen2.FieldMoves")
  local Screens = require("src.ui.Screens")

  local DESTINATIONS = {
    johto = {
      { label = "NEW BARK TOWN",    spawn = "SPAWN_NEW_BARK",     map = "NEW_BARK_TOWN",       x = 13, y = 6  },
      { label = "CHERRYGROVE CITY", spawn = "SPAWN_CHERRYGROVE",  map = "CHERRYGROVE_CITY",    x = 29, y = 4  },
      { label = "VIOLET CITY",      spawn = "SPAWN_VIOLET",       map = "VIOLET_CITY",         x = 31, y = 26 },
      { label = "AZALEA TOWN",      spawn = "SPAWN_AZALEA",       map = "AZALEA_TOWN",         x = 15, y = 10 },
      { label = "GOLDENROD CITY",   spawn = "SPAWN_GOLDENROD",    map = "GOLDENROD_CITY",      x = 15, y = 28 },
      { label = "ECRUTEAK CITY",    spawn = "SPAWN_ECRUTEAK",     map = "ECRUTEAK_CITY",       x = 23, y = 28 },
      { label = "OLIVINE CITY",     spawn = "SPAWN_OLIVINE",      map = "OLIVINE_CITY",        x = 13, y = 22 },
      { label = "CIANWOOD CITY",    spawn = "SPAWN_CIANWOOD",     map = "CIANWOOD_CITY",       x = 23, y = 44 },
      { label = "MAHOGANY TOWN",    spawn = "SPAWN_MAHOGANY",     map = "MAHOGANY_TOWN",       x = 15, y = 14 },
      { label = "LAKE OF RAGE",     spawn = "SPAWN_LAKE_OF_RAGE", map = "LAKE_OF_RAGE",        x = 21, y = 29 },
      { label = "BLACKTHORN CITY",  spawn = "SPAWN_BLACKTHORN",   map = "BLACKTHORN_CITY",     x = 21, y = 30 },
      { label = "MT. SILVER",       spawn = "SPAWN_MT_SILVER",    map = "SILVER_CAVE_OUTSIDE", x = 23, y = 20 },
    },
    kanto = {
      { label = "PALLET TOWN",      spawn = "SPAWN_PALLET",      map = "PALLET_TOWN",      x = 5,  y = 6  },
      { label = "VIRIDIAN CITY",    spawn = "SPAWN_VIRIDIAN",    map = "VIRIDIAN_CITY",    x = 23, y = 26 },
      { label = "PEWTER CITY",      spawn = "SPAWN_PEWTER",      map = "PEWTER_CITY",      x = 13, y = 26 },
      { label = "CERULEAN CITY",    spawn = "SPAWN_CERULEAN",    map = "CERULEAN_CITY",    x = 19, y = 22 },
      { label = "VERMILION CITY",   spawn = "SPAWN_VERMILION",   map = "VERMILION_CITY",   x = 9,  y = 6  },
      { label = "ROCK TUNNEL",      spawn = "SPAWN_ROCK_TUNNEL", map = "ROUTE_10_NORTH",   x = 11, y = 2  },
      { label = "LAVENDER TOWN",    spawn = "SPAWN_LAVENDER",    map = "LAVENDER_TOWN",    x = 5,  y = 6  },
      { label = "CELADON CITY",     spawn = "SPAWN_CELADON",     map = "CELADON_CITY",     x = 29, y = 10 },
      { label = "SAFFRON CITY",     spawn = "SPAWN_SAFFRON",     map = "SAFFRON_CITY",     x = 9,  y = 30 },
      { label = "FUCHSIA CITY",     spawn = "SPAWN_FUCHSIA",     map = "FUCHSIA_CITY",     x = 19, y = 28 },
      { label = "CINNABAR ISLAND",  spawn = "SPAWN_CINNABAR",    map = "CINNABAR_ISLAND",  x = 11, y = 12 },
      { label = "INDIGO PLATEAU",   spawn = "SPAWN_INDIGO",      map = "ROUTE_23",          x = 9,  y = 6  },
    },
  }

  local SPAWN_TO_LANDMARK = {}
  for _, row in ipairs(FieldMoves.FLYPOINTS or {}) do
    SPAWN_TO_LANDMARK[row.spawn] = row.landmark
  end

  local function showText(game, text, after)
    local TextBox = require("src.render.TextBox")
    game.stack:push(TextBox.new(game, text, after))
  end

  local function partyKnowsFly(game)
    local party = game and game.save and game.save.party or {}
    for _, mon in ipairs(party) do
      if not mon.egg then
        for _, move in ipairs(mon.moves or {}) do
          local id = type(move) == "table" and (move.id or move.move) or move
          if id == "FLY" then return true end
        end
      end
    end
    return false
  end

  local function isVisited(game, dest)
    -- Exact v1.0.3 visited-destination logic.
    return FieldMoves.hasVisitedSpawn(game and game.save, dest.spawn)
  end

  local function visitedList(game, region)
    local out = {}
    local landmarks = game and game.data and game.data.gen2Landmarks
    local landmarkTable = landmarks and landmarks.landmarks or {}
    for _, dest in ipairs(DESTINATIONS[region] or {}) do
      if isVisited(game, dest) then
        local landmarkId = SPAWN_TO_LANDMARK[dest.spawn]
        local landmark = landmarkId and landmarkTable[landmarkId]
        out[#out + 1] = {
          dest = dest,
          landmark = landmarkId,
          index = landmark and landmark.index or nil,
        }
      end
    end
    return out
  end

  local function pushMenu(game, title, items)
    local Menu = require("src.ui.Menu")
    local menu = Menu.new(game, items, {
      title = title,
      tx = 1,
      ty = 1,
      tw = 18,
      maxVisible = 7,
      cancelable = true,
    })
    game.stack:push(menu)
  end

  local function doFly(game, dest)
    -- Exact v1.0.3 behavior. The destination screen is already gone here;
    -- this closes the remaining UNIVERSAL FLY submenu so Fly starts now.
    if game and game.stack and game.stack:top() then
      game.stack:pop()
    end

    local world = game and game.world
    if world and type(world.flyTo) == "function" then
      local ok = world:flyTo(dest.spawn)
      if not ok then showText(game, "CAN'T FLY THERE.\nTRY AGAIN.") end
      return
    end

    local ok, reason = mod.world:warpTo(dest.map, dest.x, dest.y, "down")
    if not ok then
      showText(game, "CAN'T FLY THERE.\n" .. tostring(reason or "TRY AGAIN."))
    end
  end

  local function openDestinationMap(game, region)
    local rows = visitedList(game, region)
    if #rows == 0 then
      showText(game, "NO VISITED FLY\nDESTINATIONS HERE.")
      return
    end

    -- The town-map screen uses the same map artwork as the player's Pokegear.
    -- We use townMap mode (not fly-list mode), then move its cursor only among
    -- the already-visited Fly destinations from v1.0.3.
    local regionLandmark = region == "kanto"
      and "LANDMARK_PALLET_TOWN"
      or "LANDMARK_NEW_BARK_TOWN"

    local mapScreen
    local ok, built = pcall(Screens.build, game, "Gen2Pokegear", {
      save = game.save,
      currentLandmark = regionLandmark,
      townMap = true,
      onClose = function() end,
    })

    if not ok or not built then
      showText(game, "COULDN'T OPEN\nPOKEGEAR MAP.")
      return
    end
    mapScreen = built

    local selected = 1
    local originalUpdate = mapScreen.update

    local function applyCursor()
      local row = rows[selected]
      if row and row.index ~= nil then
        -- Built-in Pokegear uses mapCursor. Compatible replacement screens may
        -- expose the same field; assigning it is harmless when they do not.
        mapScreen.mapCursor = row.index
      end
      mapScreen.universalFlyLabel = row and row.dest and row.dest.label or nil
    end
    applyCursor()

    mapScreen.update = function(self, dt)
      local input = game and game.input
      if not input then
        if originalUpdate then return originalUpdate(self, dt) end
        return
      end

      -- Natural menu direction: DOWN advances, UP goes back. This deliberately
      -- corrects the reversed behavior seen in the previous experimental build.
      if input:wasPressed("down") then
        selected = selected < #rows and selected + 1 or 1
        applyCursor()
        return
      elseif input:wasPressed("up") then
        selected = selected > 1 and selected - 1 or #rows
        applyCursor()
        return
      elseif input:wasPressed("a") then
        local row = rows[selected]
        if row and row.dest then
          if game.stack and game.stack:top() == self then game.stack:pop() end
          doFly(game, row.dest)
        end
        return
      elseif input:wasPressed("b") then
        if game.stack and game.stack:top() == self then game.stack:pop() end
        return
      end

      -- Preserve the screen's normal animation/update work on frames where no
      -- Universal Fly navigation input was handled.
      if originalUpdate then return originalUpdate(self, dt) end
    end

    game.stack:push(mapScreen)
  end

  local function openUniversalFly(game)
    if not partyKnowsFly(game) then
      showText(game, "A POKEMON MUST KNOW\nFLY FIRST.")
      return
    end

    local johtoCount = #visitedList(game, "johto")
    local kantoCount = #visitedList(game, "kanto")

    local items = {
      {
        label = ("JOHTO (%d)"):format(johtoCount),
        onSelect = function() openDestinationMap(game, "johto") end,
      },
      {
        label = ("KANTO (%d)"):format(kantoCount),
        onSelect = function() openDestinationMap(game, "kanto") end,
      },
      { label = "CANCEL", onSelect = function() end },
    }

    pushMenu(game, "FLYING", items)
  end

  -- Exact v1.0.3 START-menu injection.
  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items) or items
    mod.ui.insertBefore(items, "OPTION", {
      label = "FLYING",
      onSelect = function() openUniversalFly(game) end,
    })
    return items
  end, 120)
end
