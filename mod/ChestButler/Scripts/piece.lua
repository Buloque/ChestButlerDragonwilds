-- Carrega DA_ChestButler do .pak, herda dados do Baú de Freixo, registra no subsistema e desbloqueia.
local DA_PKG = "/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler/DA_ChestButler"
local DA_PATH = DA_PKG .. ".DA_ChestButler"
local ASH_DA_PKG = "/Game/Gameplay/BaseBuilding/Data/BuildingPieces/Furniture/Storage/BUILDPIECE_Chest_Small"
local ASH_DA_PATH = ASH_DA_PKG .. ".BUILDPIECE_Chest_Small"
local PERSIST_ID = "ChestButler_AshChest_v1"
local CATALOGUE_INDEX = 1144

local ASH_FIELDS = {
  "DerivedData",
  "BuildingStabilityProfileRowHandle",
  "BuildXpEvent",
  "BuildingPieceProxyData",
  "Category",
  "PieceTag",
  "BuildableActor",
  "Requirements",
  "ReducedRefundedMaterials",
  "ShelterRequirementIcon",
  "ShelterRequirementText",
  "ConstructionXPOnBuild",
}

return function(mod)
  local valid = mod.valid
  local da_cached, ash_cached, logged_da, ash_copied = nil, nil, false, false
  local last_sub_obj, last_sub_key, last_prog, last_lang = nil, nil, nil, nil

  local function find_da()
    local obj = StaticFindObject and StaticFindObject(DA_PATH)
    if valid(obj) then return obj end
    if LoadAsset then
      pcall(LoadAsset, DA_PKG)
      pcall(LoadAsset, DA_PATH)
      obj = StaticFindObject and StaticFindObject(DA_PATH)
      if valid(obj) then return obj end
    end
    local arh = StaticFindObject and StaticFindObject("/Script/AssetRegistry.Default__AssetRegistryHelpers")
    if valid(arh) and arh.GetAsset then
      local ok_ue, ue = pcall(require, "UEHelpers")
      if ok_ue and ue and ue.FindOrAddFName then
        local ok_g, asset = pcall(function()
          return arh:GetAsset({ PackageName = ue.FindOrAddFName(DA_PKG), AssetName = ue.FindOrAddFName("DA_ChestButler") })
        end)
        if ok_g and valid(asset) then return asset end
      end
    end
  end

  local function load_da()
    if valid(da_cached) then return da_cached end
    local da = find_da()
    if not valid(da) then return nil end
    da_cached = da
    if not logged_da then
      logged_da = true
      mod.log("pak DA_ChestButler carregado")
    end
    return da
  end

  local function load_ash()
    if valid(ash_cached) then return ash_cached end
    local ash = StaticFindObject and StaticFindObject(ASH_DA_PATH)
    if not valid(ash) and LoadAsset then
      pcall(LoadAsset, ASH_DA_PKG)
      pcall(LoadAsset, ASH_DA_PATH)
      ash = StaticFindObject and StaticFindObject(ASH_DA_PATH)
    end
    if valid(ash) then
      ash_cached = ash
      return ash
    end
  end

  local function sync_from_ash(da, ash)
    for _, field in ipairs(ASH_FIELDS) do
      pcall(function() da[field] = ash[field] end)
    end
    pcall(function() da.bIgnoreAutomaticUnlocks = true end)
    pcall(function() da.bOnlyAvailableToHost = false end)
    local idx = nil
    pcall(function() idx = da.BuildingPieceDataIndex end)
    ash_copied = true
    mod.log("peça: herdou dados de BUILDPIECE_Chest_Small (idx=" .. tostring(idx) .. ")")
  end

  local function map_has(map, key)
    if not map or not map.Find then return false end
    local ok, v = pcall(function() return map:Find(key) end)
    if not ok or v == nil then return false end
    if type(v) == "userdata" then
      local ok_g, got = pcall(function() return v:get() end)
      if ok_g then return got ~= nil end
    end
    return true
  end

  local function live_subsystems()
    local out = {}
    local subs = FindAllOf and FindAllOf("BuildingPieceSubsystem")
    if not subs then return out end
    for _, sub in pairs(subs) do
      if valid(sub) then
        local ok_fn, fn = pcall(function() return sub:GetFullName() end)
        if not (ok_fn and type(fn) == "string" and fn:find("Default__", 1, true)) then
          out[#out + 1] = { sub = sub, key = (ok_fn and fn) or sub }
        end
      end
    end
    return out
  end

  local function register_subsystem(da)
    local live = live_subsystems()
    if #live == 0 then return nil end
    local idx = nil
    pcall(function() idx = da.BuildingPieceDataIndex end)
    if type(idx) ~= "number" or idx < 0 then idx = CATALOGUE_INDEX end
    for _, item in ipairs(live) do
      local sub = item.sub
      pcall(function()
        local m = sub.PersistenceIDToDataMap
        if m and not map_has(m, PERSIST_ID) then m:Add(PERSIST_ID, da) end
      end)
      pcall(function()
        local m = sub.PersistenceIDToBuildingPieceDataMap
        if m and not map_has(m, PERSIST_ID) then m:Add(PERSIST_ID, da) end
      end)
      pcall(function()
        local m = sub.InternalNameToDataMap
        if m and not map_has(m, "DA_ChestButler") then m:Add("DA_ChestButler", da) end
      end)
      pcall(function()
        local im = sub.BuildingPieceDataIndexToBuildingPieceData
        if im and not map_has(im, idx) then im:Add(idx, da) end
        local num = sub.NumBuildingPieceDatas or 0
        if type(num) == "number" and num < idx + 1 then
          sub.NumBuildingPieceDatas = idx + 1
        end
      end)
    end
    return live[1]
  end

  local function unlock_piece(da, ash)
    if not valid(ash) then return end
    local pc = mod.local_player_controller and mod.local_player_controller() or (FindFirstOf and FindFirstOf("PlayerController"))
    if not valid(pc) then return end
    local ok_p, prog = pcall(function() return pc.ProgressComponent end)
    if not (ok_p and valid(prog) and prog.UnlockBuildings) then return end
    local prog_key = prog
    pcall(function() prog_key = prog:GetFullName() end)
    if prog_key == last_prog then return end
    local ash_unlocked = false
    if prog.IsBuildingUnlocked then
      local ok_a, res = pcall(function() return prog:IsBuildingUnlocked(ash) end)
      ash_unlocked = ok_a and res == true
    end
    if not ash_unlocked then return end
    if prog.IsBuildingUnlocked then
      local ok_d, has_da = pcall(function() return prog:IsBuildingUnlocked(da) end)
      if ok_d and has_da == true then
        last_prog = prog_key
        return
      end
    end
    local ok_u = pcall(function() prog:UnlockBuildings({ da }) end)
    if ok_u then
      last_prog = prog_key
      mod.log("peça: DA_ChestButler desbloqueado junto com BUILDPIECE_Chest_Small")
    end
  end

  local function apply_piece_lang(da)
    if not (mod.tr and mod.lang) then return end
    local l = mod.lang()
    if l == last_lang then return end
    last_lang = l
    if FText then
      pcall(function() da.DisplayName = FText(mod.tr("piece_name")) end)
      pcall(function() da.Description = FText(mod.tr("piece_desc")) end)
    end
  end

  local function step()
    local da = load_da()
    if not da then return end
    apply_piece_lang(da)
    local ash = load_ash()
    if not ash_copied and valid(ash) then
      sync_from_ash(da, ash)
    end
    local live = live_subsystems()
    if live[1] and (not valid(last_sub_obj) or live[1].key ~= last_sub_key) then
      local first = register_subsystem(da)
      if first then
        last_sub_obj, last_sub_key = first.sub, first.key
        mod.log("subsistema: DA_ChestButler registrado")
      end
    end
    unlock_piece(da, ash)
  end

  local first_ok, first_err = pcall(step)
  if not first_ok then mod.log("peça: " .. tostring(first_err)) end
  LoopInGameThreadWithDelay(1500, function()
    local ok, err = pcall(step)
    if not ok then mod.log("peça: " .. tostring(err)) end
  end)
end
