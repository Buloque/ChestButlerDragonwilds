-- Controles dentro da janela de baú. Sem ligar delegates: caixas de marcação lidas a cada 150 ms,
-- porque IsChecked() guarda o clique até ser lido.
-- shortcut: textos só em pt-BR; adicionar en-US quando a interface estiver estável.
local PANEL = "WBP_WorldActorInventory_MainPanel_C"
local VISIBLE, COLLAPSED = 0, 1
local LABEL_SIZE, SUMMARY_SIZE, VISIBLE_ROWS, TRACK_H = 11, 10, 6, 136
local ICON_LMB = "/Game/Art/UI/Inputs/Mouse/T_Mouse-Buttons-Left.T_Mouse-Buttons-Left"
local ICON_RMB = "/Game/Art/UI/Inputs/Mouse/T_Mouse-Buttons-Right.T_Mouse-Buttons-Right"
local ICON_SHIFT = "/Game/Art/UI/Inputs/Keyboard/T_Keys-Special-Shift.T_Keys-Special-Shift"
local GOLD = { SpecifiedColor = { R = 0.90, G = 0.76, B = 0.44, A = 1.0 }, ColorUseRule = 0 }
local MUTED = { SpecifiedColor = { R = 0.76, G = 0.73, B = 0.68, A = 1.0 }, ColorUseRule = 0 }
local WHITE = { SpecifiedColor = { R = 1.0, G = 1.0, B = 1.0, A = 1.0 }, ColorUseRule = 0 }
local SHADOW = { R = 0.0, G = 0.0, B = 0.0, A = 0.9 }
local CARD_BG = { R = 0.02, G = 0.015, B = 0.012, A = 0.35 }
local BTN_BG = { R = 0.14, G = 0.11, B = 0.07, A = 0.78 }
local BTN_HOVER = { R = 0.20, G = 0.15, B = 0.09, A = 0.90 }
local BTN_PRIMARY = { R = 0.24, G = 0.18, B = 0.08, A = 0.88 }
local BTN_PRIMARY_HOVER = { R = 0.34, G = 0.25, B = 0.11, A = 0.95 }
local BTN_CLICK = { R = 0.45, G = 0.34, B = 0.14, A = 0.98 }
local INPUT_BG = { R = 0.02, G = 0.018, B = 0.015, A = 0.72 }
local ROW_A = { R = 0.08, G = 0.065, B = 0.05, A = 0.28 }
local ROW_B = { R = 0.03, G = 0.025, B = 0.02, A = 0.14 }
local ROW_HOVER = { R = 0.01, G = 0.01, B = 0.01, A = 0.68 }
local ROW_CLICK = { R = 0.32, G = 0.24, B = 0.10, A = 0.75 }
local OUTLINE_GOLD = { SpecifiedColor = { R = 0.58, G = 0.45, B = 0.24, A = 0.75 }, ColorUseRule = 0 }
local OUTLINE_SUBTLE = { SpecifiedColor = { R = 0.42, G = 0.34, B = 0.20, A = 0.45 }, ColorUseRule = 0 }
local FILL = { Value = 1.0, SizeRule = 1 }
local VCENTER = 2
local FLAT_BRUSHES = {
  "UncheckedImage", "UncheckedHoveredImage", "UncheckedPressedImage",
  "CheckedImage", "CheckedHoveredImage", "CheckedPressedImage",
  "UndeterminedImage", "UndeterminedHoveredImage", "UndeterminedPressedImage",
  "BackgroundImage", "BackgroundHoveredImage", "BackgroundPressedImage",
}
local MODES = {
  { "default", "mode_default", "mode_default_desc" },
  { "strict_type", "mode_strict_type", "mode_strict_type_desc" },
  { "same_items", "mode_same_items", "mode_same_items_desc" },
  { "blocked", "mode_blocked", "mode_blocked_desc" },
}

return function(mod)
  local valid, settings = mod.valid, mod.settings
  local tr = mod.tr or function(k) return k end
  local get_lang = mod.lang or function() return "pt" end
  local panel, view, serial, wait, last_error = nil, nil, 0, 0, nil
  local session = os.time()

  local function new(tree, class)
    serial = serial + 1
    local widget = StaticConstructObject(StaticFindObject("/Script/UMG." .. class), tree,
      FName("ChestButler_" .. class .. "_" .. session .. "_" .. serial))
    assert(valid(widget), "não criou " .. class)
    return widget
  end

  local function find_native_font(navigation)
    for _, name in ipairs({ "LabelNameHorizontalBox", "LinkableOptionHorizontalBox" }) do
      local box = navigation[name]
      if valid(box) then
        local ok, count = pcall(function() return box:GetChildrenCount() end)
        if ok and type(count) == "number" then
          for i = 0, count - 1 do
            local child = box:GetChildAt(i)
            if valid(child) then
              local has_font, font = pcall(function()
                local f = child.Font
                if f and type(f.Size) == "number" and f.Size > 0 then return f end
              end)
              if has_font and font then return font end
            end
          end
        end
      end
    end
  end

  local function style_text(block, size, native_font)
    pcall(function()
      if native_font then block:SetFont(native_font) end
      local f = block.Font
      if f then
        f.Size = size
        block:SetFont(f)
      end
    end)
  end

  local function set_color(block, color)
    pcall(function() block:SetColorAndOpacity(color) end)
  end

  local function style_border(b, color, outline)
    pcall(function() b:SetBrushColor(color) end)
    if outline then
      pcall(function()
        local bg = b.Background
        bg.DrawAs = 4
        bg.OutlineSettings.Width = 1.0
        bg.OutlineSettings.Color = outline
        bg.OutlineSettings.RoundingType = 0 -- FixedRadius: sem virar oval em caixas estreitas
        bg.OutlineSettings.CornerRadii = { X = 2, Y = 2, Z = 2, W = 2 }
        b.Background = bg
      end)
    end
  end

  local function card(tree, parent, color, pad, outline)
    local b = new(tree, "Border")
    style_border(b, color, outline or OUTLINE_SUBTLE)
    pcall(function() b:SetPadding(pad) end)
    parent:AddChild(b)
    return b
  end

  local function text(tree, parent, value, size, native_font)
    local block = new(tree, "TextBlock")
    block:SetText(FText(value))
    style_text(block, size or SUMMARY_SIZE, native_font)
    parent:AddChild(block)
    return block
  end

  local function checkbox(tree, row, label, native_font)
    local box = new(tree, "CheckBox")
    box.IsFocusable = false -- não roubar Esc/Tab da janela do jogo
    local caption = new(tree, "TextBlock")
    caption:SetText(FText(label))
    style_text(caption, LABEL_SIZE, native_font)
    box:SetContent(caption)
    row:AddChildToHorizontalBox(box):SetPadding({ Left = 2, Top = 1, Right = 8, Bottom = 1 })
    return box, caption
  end

  local function make_flat_clickable(box)
    pcall(function()
      local st = box.WidgetStyle
      st.CheckBoxType = 1 -- ToggleButton: sem caixinha de check
      for _, key in ipairs(FLAT_BRUSHES) do
        local brush = st[key]
        if brush then brush.DrawAs = 0 end -- ESlateBrushDrawType::NoDrawType (sem brilho branco)
      end
      box.WidgetStyle = st
    end)
  end

  local function button(tree, row, label, native_font, bg, pad, buttons)
    local base = bg or BTN_BG
    local hover = (bg == BTN_PRIMARY) and BTN_PRIMARY_HOVER or BTN_HOVER
    local border = new(tree, "Border")
    style_border(border, base, OUTLINE_GOLD)
    pcall(function() border:SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = 0 }) end)
    local box = new(tree, "CheckBox")
    box.IsFocusable = false
    make_flat_clickable(box)
    local inner = new(tree, "Border")
    pcall(function() inner:SetBrushColor({ R = 0, G = 0, B = 0, A = 0 }) end)
    pcall(function() inner:SetPadding(pad or { Left = 8, Top = 3, Right = 8, Bottom = 3 }) end)
    local caption = new(tree, "TextBlock")
    caption:SetText(FText(label))
    style_text(caption, LABEL_SIZE, native_font)
    if bg == BTN_PRIMARY then set_color(caption, GOLD) end
    inner:SetContent(caption)
    box:SetContent(inner)
    border:SetContent(box)
    local slot = row:AddChildToHorizontalBox(border)
    pcall(function() slot:SetPadding({ Left = 2, Top = 1, Right = 4, Bottom = 1 }); slot:SetVerticalAlignment(VCENTER) end)
    if buttons then buttons[box] = { box = box, border = border, base = base, hover = hover, flash = 0 } end
    return box, caption, border
  end

  local function load_tex(path)
    local tex = StaticFindObject and StaticFindObject(path)
    if valid(tex) then return tex end
    if LoadAsset then
      local pkg = path:match("^(.-)%.[^%.]+$") or path
      pcall(LoadAsset, pkg)
      pcall(LoadAsset, path)
      tex = StaticFindObject and StaticFindObject(path)
      if valid(tex) then return tex end
    end
  end

  local function hint_icon(tree, row, tex, fallback, w, h, native_font, pad_r)
    h = h or 24
    w = w or h
    if valid(tex) then
      local box = new(tree, "SizeBox")
      pcall(function() box:SetWidthOverride(w); box:SetHeightOverride(h) end)
      local img = new(tree, "Image")
      pcall(function() img:SetDesiredSizeOverride({ X = w, Y = h }) end)
      pcall(function() img:SetBrushFromTexture(tex, false) end)
      box:SetContent(img)
      local slot = row:AddChildToHorizontalBox(box)
      pcall(function() slot:SetVerticalAlignment(VCENTER); slot:SetPadding({ Right = pad_r or 3 }) end)
      return box
    end
    local cap = new(tree, "TextBlock")
    cap:SetText(FText(fallback))
    style_text(cap, 11, native_font)
    set_color(cap, GOLD)
    local slot = row:AddChildToHorizontalBox(cap)
    pcall(function() slot:SetVerticalAlignment(VCENTER); slot:SetPadding({ Right = pad_r or 3 }) end)
    return cap
  end

  local function hint_text(tree, row, value, native_font, pad_r)
    local cap = new(tree, "TextBlock")
    cap:SetText(FText(value))
    style_text(cap, 12, native_font)
    set_color(cap, WHITE)
    pcall(function() cap:SetShadowOffset({ X = 1, Y = 1 }); cap:SetShadowColorAndOpacity(SHADOW) end)
    local slot = row:AddChildToHorizontalBox(cap)
    pcall(function() slot:SetVerticalAlignment(VCENTER); slot:SetPadding({ Right = pad_r or 4 }) end)
    return cap
  end

  local function dark_input(tree, navigation, hint, initial_text, native_font)
    local border = new(tree, "Border")
    style_border(border, INPUT_BG, OUTLINE_SUBTLE)
    pcall(function() border:SetPadding({ Left = 6, Top = 3, Right = 6, Bottom = 3 }) end)
    local input = new(tree, "EditableText")
    pcall(function()
      if valid(navigation.ChestNameText) then input.WidgetStyle = navigation.ChestNameText.WidgetStyle end
    end)
    pcall(function()
      local f = input.WidgetStyle.Font
      if f then
        if native_font and native_font.FontObject then f.FontObject = native_font.FontObject end
        f.Size = LABEL_SIZE
        input.WidgetStyle.Font = f
      end
    end)
    pcall(function() input:SetHintText(FText(hint)) end)
    if initial_text then pcall(function() input:SetText(FText(initial_text)) end) end
    border:SetContent(input)
    return border, input
  end

  local function class_name(widget)
    return widget:GetClass():GetFName():ToString()
  end

  -- Sobe a partir de widgets conhecidos até a coluna da janela (a linha do nome fica numa
  -- caixa horizontal, junto de "Vinculado" e "Privado"). Registra o caminho para diagnóstico.
  local function find_column(navigation)
    for _, name in ipairs({ "WorldInventoryBody", "LabelNameHorizontalBox" }) do
      local widget, chain = navigation[name], { name }
      for _ = 1, 8 do
        if not valid(widget) then break end
        widget = widget:GetParent()
        if not valid(widget) then break end
        local class = class_name(widget)
        chain[#chain + 1] = class
        if class == "VerticalBox" then
          mod.log("janela: " .. table.concat(chain, " > "))
          return widget
        end
      end
      mod.log("janela sem coluna: " .. table.concat(chain, " > "))
    end
  end

  -- Preferência: dentro da janela do baú. Reserva: logo abaixo dela, sobre a tela.
  local function build()
    local navigation = panel.VerticalNavigation
    assert(valid(navigation), "janela sem VerticalNavigation")
    local column, canvas = find_column(navigation), nil
    local tree = navigation.WidgetTree
    if not column then
      tree = panel.WidgetTree
      canvas = tree.RootWidget
      assert(valid(canvas) and class_name(canvas) == "CanvasPanel", "janela sem lugar para os controles")
    end
    local native_font = find_native_font(navigation)
    mod.log(native_font and ("fonte nativa: " .. tostring(native_font.Size)) or "fonte padrão")
    local vanilla_options = {}
    local name_box = navigation.LabelNameHorizontalBox
    local opt_parent = valid(name_box) and name_box:GetParent()
    if valid(opt_parent) and class_name(opt_parent) == "HorizontalBox" then
      vanilla_options[1] = opt_parent
    else
      for _, k in ipairs({ "LabelNameHorizontalBox", "LinkableOptionHorizontalBox", "PrivateOptionHorizontalBox" }) do
        if valid(navigation[k]) then vanilla_options[#vanilla_options + 1] = navigation[k] end
      end
    end
    local v = { root = new(tree, "VerticalBox"), modes = {}, mode_texts = {}, rows = {}, buttons = {}, list = {}, offset = 0, query = "",
      rmb_was_down = false, pending_qty_item = nil, slider_val = 1.0, vanilla_options = vanilla_options,
      last_actor = nil, last_butler = false, tree = tree, native_font = native_font, lang = get_lang() }
    v.store_card = card(tree, v.root, CARD_BG, { Left = 6, Top = 4, Right = 6, Bottom = 4 })
    local store_box = new(tree, "VerticalBox")
    v.store_card:SetContent(store_box)
    v.store_row = new(tree, "HorizontalBox")
    store_box:AddChild(v.store_row)
    v.store, v.store_text, v.store_btn = button(tree, v.store_row, tr("btn_store"), native_font, BTN_PRIMARY, nil, v.buttons)
    v.tidy, v.tidy_text, v.tidy_btn = button(tree, v.store_row, tr("btn_tidy"), native_font, BTN_BG, nil, v.buttons)
    v.send_all, v.send_all_text, v.send_all_btn = button(tree, v.store_row, tr("btn_take_all"), native_font, BTN_BG, nil, v.buttons)
    v.opts_row = new(tree, "HorizontalBox")
    local opts_slot = store_box:AddChild(v.opts_row)
    pcall(function() opts_slot:SetPadding({ Top = 2 }) end)
    v.mix, v.mix_text = checkbox(tree, v.opts_row, tr("opt_mix"), native_font)
    v.auto_store, v.auto_store_text = checkbox(tree, v.opts_row, tr("opt_auto_store"), native_font)
    v.include_hotbar, v.include_hotbar_text = checkbox(tree, v.opts_row, tr("opt_hotbar"), native_font)

    v.filter_card = card(tree, v.root, CARD_BG, { Left = 6, Top = 4, Right = 6, Bottom = 4 })
    local filter_box = new(tree, "VerticalBox")
    v.filter_card:SetContent(filter_box)
    v.filter_row = new(tree, "HorizontalBox")
    filter_box:AddChild(v.filter_row)
    for i, mode in ipairs(MODES) do v.modes[i], v.mode_texts[i] = checkbox(tree, v.filter_row, tr(mode[2]), native_font) end
    v.summary = text(tree, filter_box, "", SUMMARY_SIZE, native_font)
    set_color(v.summary, MUTED)
    pcall(function() v.summary:SetAutoWrapText(true) end)

    v.extractor = card(tree, v.root, CARD_BG, { Left = 8, Top = 6, Right = 8, Bottom = 6 })
    local ext_box = new(tree, "VerticalBox")
    v.extractor:SetContent(ext_box)
    local ext_head = new(tree, "HorizontalBox")
    ext_box:AddChild(ext_head)
    v.ext_title = new(tree, "TextBlock")
    v.ext_title:SetText(FText(tr("ext_title")))
    style_text(v.ext_title, LABEL_SIZE, native_font)
    set_color(v.ext_title, GOLD)
    local title_slot = ext_head:AddChildToHorizontalBox(v.ext_title)
    pcall(function() title_slot:SetSize(FILL); title_slot:SetVerticalAlignment(VCENTER) end)
    v.refresh, v.refresh_text, v.refresh_btn = button(tree, ext_head, tr("btn_refresh"), native_font, BTN_BG, nil, v.buttons)

    local search_wrap
    search_wrap, v.search = dark_input(tree, navigation, tr("search_hint"), nil, native_font)
    local sw_slot = ext_box:AddChild(search_wrap)
    pcall(function() sw_slot:SetPadding({ Left = 0, Top = 4, Right = 0, Bottom = 2 }) end)

    local inputs = panel.InventoryInputs
    local take_all = valid(inputs) and inputs.InputsTakeAll
    local footer_box = valid(take_all) and take_all:GetParent()
    local inputs_tree = valid(inputs) and inputs.WidgetTree
    local hint_tree = (valid(footer_box) and valid(inputs_tree)) and inputs_tree or tree
    v.hint_row = new(hint_tree, "HorizontalBox")
    if valid(footer_box) and valid(inputs_tree) then
      v.vanilla_inputs = {}
      for _, k in ipairs({ "InputsTakeAll", "InputsFillStacks", "InputsSort", "InputsSort_Gamepad" }) do
        if valid(inputs[k]) then v.vanilla_inputs[#v.vanilla_inputs + 1] = inputs[k] end
      end
      footer_box:AddChild(v.hint_row)
      v.hint_row:SetVisibility(COLLAPSED)
    else
      local hr_slot = ext_box:AddChild(v.hint_row)
      pcall(function() hr_slot:SetPadding({ Top = 2, Bottom = 2 }) end)
    end
    local tex_lmb, tex_rmb, tex_shift = load_tex(ICON_LMB), load_tex(ICON_RMB), load_tex(ICON_SHIFT)
    v.hint_labels = {
      pull1 = hint_text(hint_tree, v.hint_row, tr("hint_pull_1"), native_font, 5),
      lmb1 = hint_icon(hint_tree, v.hint_row, tex_lmb, tr("key_lmb"), 24, 24, native_font, 14),
      stack = hint_text(hint_tree, v.hint_row, tr("hint_stack"), native_font, 5),
      sh1 = hint_icon(hint_tree, v.hint_row, tex_shift, tr("key_shift"), 44, 24, native_font, 3),
      plus1 = hint_text(hint_tree, v.hint_row, "+", native_font, 3),
      lmb2 = hint_icon(hint_tree, v.hint_row, tex_lmb, tr("key_lmb"), 24, 24, native_font, 14),
      qty = hint_text(hint_tree, v.hint_row, tr("hint_qty"), native_font, 5),
      rmb1 = hint_icon(hint_tree, v.hint_row, tex_rmb, tr("key_rmb"), 24, 24, native_font, 14),
      all = hint_text(hint_tree, v.hint_row, tr("hint_all"), native_font, 5),
      sh2 = hint_icon(hint_tree, v.hint_row, tex_shift, tr("key_shift"), 44, 24, native_font, 3),
      plus2 = hint_text(hint_tree, v.hint_row, "+", native_font, 3),
      rmb2 = hint_icon(hint_tree, v.hint_row, tex_rmb, tr("key_rmb"), 24, 24, native_font, 0),
    }

    v.qty_bar = card(tree, ext_box, BTN_BG, { Left = 6, Top = 3, Right = 6, Bottom = 3 })
    local qty_row = new(tree, "HorizontalBox")
    v.qty_bar:SetContent(qty_row)
    v.qty_label = new(tree, "TextBlock")
    v.qty_label:SetText(FText(tr("qty_label")))
    style_text(v.qty_label, SUMMARY_SIZE, native_font)
    set_color(v.qty_label, GOLD)
    local ql_slot = qty_row:AddChildToHorizontalBox(v.qty_label)
    pcall(function() ql_slot:SetSize(FILL); ql_slot:SetVerticalAlignment(VCENTER) end)
    local qty_size = new(tree, "SizeBox")
    pcall(function() qty_size:SetWidthOverride(48) end)
    local qty_wrap
    qty_wrap, v.qty = dark_input(tree, navigation, tr("qty_hint"), "5", native_font)
    qty_size:SetContent(qty_wrap)
    local qs_slot = qty_row:AddChildToHorizontalBox(qty_size)
    pcall(function() qs_slot:SetVerticalAlignment(VCENTER); qs_slot:SetPadding({ Right = 4 }) end)
    v.qty_ok, v.qty_ok_text = button(tree, qty_row, tr("btn_pull"), native_font, BTN_PRIMARY, { Left = 8, Top = 2, Right = 8, Bottom = 2 }, v.buttons)
    v.qty_cancel, v.qty_cancel_text = button(tree, qty_row, tr("btn_cancel"), native_font, ROW_A, { Left = 6, Top = 2, Right = 6, Bottom = 2 }, v.buttons)
    v.qty_bar:SetVisibility(COLLAPSED)

    local list_row = new(tree, "HorizontalBox")
    local lr_slot = ext_box:AddChild(list_row)
    pcall(function() lr_slot:SetPadding({ Top = 4 }) end)

    v.list_vbox = new(tree, "VerticalBox")
    local lv_slot = list_row:AddChildToHorizontalBox(v.list_vbox)
    pcall(function() lv_slot:SetSize(FILL) end)

    v.scrollbar = new(tree, "VerticalBox")
    local sb_slot = list_row:AddChildToHorizontalBox(v.scrollbar)
    pcall(function() sb_slot:SetPadding({ Left = 4 }) end)

    local function scroll_btn(label)
      local wrap = new(tree, "SizeBox")
      pcall(function() wrap:SetWidthOverride(18); wrap:SetHeightOverride(18) end)
      local b = new(tree, "Border")
      style_border(b, BTN_BG, OUTLINE_GOLD)
      pcall(function()
        b:SetHorizontalAlignment(VCENTER)
        b:SetVerticalAlignment(VCENTER)
        b:SetPadding({ Left = 0, Top = 0, Right = 0, Bottom = 0 })
      end)
      local box = new(tree, "CheckBox")
      box.IsFocusable = false
      make_flat_clickable(box)
      local cap = new(tree, "TextBlock")
      cap:SetText(FText(label))
      style_text(cap, 9, native_font)
      set_color(cap, GOLD)
      box:SetContent(cap)
      b:SetContent(box)
      wrap:SetContent(b)
      v.buttons[box] = { box = box, border = b, base = BTN_BG, hover = BTN_HOVER, flash = 0 }
      v.scrollbar:AddChildToVerticalBox(wrap)
      return box
    end

    v.scroll_up = scroll_btn("▲")
    local slider_size = new(tree, "SizeBox")
    pcall(function() slider_size:SetWidthOverride(18); slider_size:SetHeightOverride(TRACK_H) end)
    v.slider = new(tree, "Slider")
    v.slider.IsFocusable = false
    pcall(function() v.slider.orientation = 1 end) -- Orient_Vertical: 1.0 = topo, 0.0 = base
    pcall(function() v.slider:SetMinValue(0.0); v.slider:SetMaxValue(1.0); v.slider:SetValue(1.0) end)
    pcall(function() v.slider:SetSliderBarColor({ R = 0.05, G = 0.04, B = 0.03, A = 0.85 }) end)
    pcall(function() v.slider:SetSliderHandleColor({ R = 0.82, G = 0.66, B = 0.34, A = 1.0 }) end)
    slider_size:SetContent(v.slider)
    local ts_slot = v.scrollbar:AddChildToVerticalBox(slider_size)
    pcall(function() ts_slot:SetPadding({ Top = 2, Bottom = 2 }) end)
    v.scroll_down = scroll_btn("▼")
    v.scrollbar:SetVisibility(COLLAPSED)
    if column then
      local slot = column:AddChildToVerticalBox(v.root)
      pcall(function() slot:SetPadding({ Left = 0, Top = 4, Right = 0, Bottom = 0 }) end)
    else
      local slot = canvas:AddChildToCanvas(v.root)
      slot:SetAnchors({ Minimum = { X = 0.54, Y = 0.47 }, Maximum = { X = 0.54, Y = 0.47 } })
      slot:SetAlignment({ X = 0.5, Y = 0 })
      slot:SetPosition({ X = 0, Y = 0 })
      slot:SetAutoSize(true)
      slot:SetZOrder(50)
    end
    v.root:SetVisibility(COLLAPSED) -- só aparece quando um baú permitido é aberto
    return v
  end

  -- Diagnóstico: registra cada mudança de estado da janela (limitado para não encher o log).
  local state, states = nil, 0
  local function trace(class, butler)
    local function read(fn)
      local ok, value = pcall(fn)
      return ok and tostring(value) or "?"
    end
    local now = "janela vis=" .. read(function() return panel:GetVisibility() end)
      .. " ativa=" .. read(function() return panel:IsActivated() end)
      .. " inv=" .. read(function() return valid(panel.VerticalNavigation.CurrentInventory) end)
      .. " api=" .. read(function() return valid(panel.WorldInventoryManagerAPI.InventoryComponent) end)
      .. " bau=" .. tostring(class)
      .. " mordomo=" .. tostring(butler)
      .. " controles=" .. read(function() return view.root:GetVisibility() end)
      .. " presos=" .. read(function() return valid(view.root:GetParent()) end)
    if now ~= state and states < 60 then
      state, states = now, states + 1
      mod.log(now)
    end
  end

  -- Baú mostrado na janela, se for um que o mod pode tocar.
  local function open_chest()
    -- Só a API: VerticalNavigation.CurrentInventory não é o baú enquanto a janela está aberta
    -- (só passa a ser quando ela fecha, e os controles piscavam).
    local api = panel.WorldInventoryManagerAPI
    local inventory = valid(api) and api.InventoryComponent
    if not valid(inventory) then return end
    local actor = inventory:GetOwner()
    if not valid(actor) then return end
    local usable, class, reason = mod.chest_inventory(actor, true)
    if usable then return actor, class end
    return nil, "recusado:" .. tostring(class) .. ":" .. tostring(reason)
  end

  local function set_vanilla_options(visible)
    local vis = visible and VISIBLE or COLLAPSED
    for _, w in ipairs(view.vanilla_options or {}) do
      if valid(w) then pcall(function() w:SetVisibility(vis) end) end
    end
  end

  local function set_footer_mode(butler)
    if not view.vanilla_inputs then return end
    local v_vis = butler and COLLAPSED or VISIBLE
    for _, w in ipairs(view.vanilla_inputs) do
      if valid(w) then pcall(function() w:SetVisibility(v_vis) end) end
    end
    if valid(view.hint_row) then
      pcall(function() view.hint_row:SetVisibility(butler and VISIBLE or COLLAPSED) end)
    end
  end

  local function sync_layout(butler, near)
    view.butler, view.near = butler, near
    set_vanilla_options(not butler)
    set_footer_mode(butler)
    view.root:SetVisibility((butler or near) and VISIBLE or COLLAPSED)
    view.store_card:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.store_row:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.opts_row:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.store_btn:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.store:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.send_all_btn:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.send_all:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.mix:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.auto_store:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.include_hotbar:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.tidy_btn:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.tidy:SetVisibility(butler and VISIBLE or COLLAPSED)
    view.extractor:SetVisibility(butler and VISIBLE or COLLAPSED)
    if not butler then
      view.qty_bar:SetVisibility(COLLAPSED)
      view.pending_qty_item = nil
    end
    local show_filters = (not butler) and near
    view.filter_card:SetVisibility(show_filters and VISIBLE or COLLAPSED)
    view.filter_row:SetVisibility(show_filters and VISIBLE or COLLAPSED)
    view.summary:SetVisibility(show_filters and VISIBLE or COLLAPSED)
  end

  local function read_query()
    local ok, q = pcall(function() return view.search:GetText():ToString() end)
    return ok and type(q) == "string" and q or ""
  end

  local function read_qty()
    local ok, raw = pcall(function() return view.qty:GetText():ToString() end)
    local n = ok and type(raw) == "string" and tonumber(raw:match("%d+"))
    return n and math.max(1, n) or 5
  end

  local function render_window(from_slider)
    local total = #view.list
    local max_off = math.max(0, total - VISIBLE_ROWS)
    view.offset = math.max(0, math.min(view.offset, max_off))
    view.scrollbar:SetVisibility(max_off > 0 and VISIBLE or COLLAPSED)
    if max_off > 0 and not from_slider then
      local sv = 1.0 - (view.offset / max_off)
      view.slider_val = sv
      pcall(function() view.slider:SetValue(sv) end)
    end
    pcall(function() view.list_vbox:ClearChildren() end)
    view.rows = {}
    if total == 0 then
      local empty = text(view.tree, view.list_vbox, tr("empty_list"), SUMMARY_SIZE, view.native_font)
      set_color(empty, MUTED)
      return
    end
    local start_i = view.offset + 1
    local end_i = math.min(total, start_i + VISIBLE_ROWS - 1)
    for idx = start_i, end_i do
      local row = view.list[idx]
      local base_color = (idx % 2 == 1) and ROW_A or ROW_B
      local row_size = new(view.tree, "SizeBox")
      pcall(function() row_size:SetHeightOverride(30); row_size:SetMinDesiredHeight(30) end)
      local row_card = new(view.tree, "Border")
      style_border(row_card, base_color, nil)
      pcall(function() row_card:SetPadding({ Left = 6, Top = 2, Right = 6, Bottom = 2 }) end)
      local hit = new(view.tree, "CheckBox")
      hit.IsFocusable = false
      make_flat_clickable(hit)
      local line = new(view.tree, "HorizontalBox")
      local img = new(view.tree, "Image")
      pcall(function() img:SetDesiredSizeOverride({ X = 22, Y = 22 }) end)
      if row.icon ~= nil then
        pcall(function() img:SetBrushFromSoftTexture(row.icon, false) end)
      end
      local img_slot = line:AddChildToHorizontalBox(img)
      pcall(function() img_slot:SetPadding({ Right = 6 }); img_slot:SetVerticalAlignment(VCENTER) end)
      local name_txt = new(view.tree, "TextBlock")
      name_txt:SetText(FText(row.name))
      style_text(name_txt, SUMMARY_SIZE, view.native_font)
      local name_slot = line:AddChildToHorizontalBox(name_txt)
      pcall(function() name_slot:SetSize(FILL); name_slot:SetVerticalAlignment(VCENTER) end)
      local count_txt = new(view.tree, "TextBlock")
      count_txt:SetText(FText("x" .. tostring(row.total)))
      style_text(count_txt, SUMMARY_SIZE, view.native_font)
      set_color(count_txt, GOLD)
      local count_slot = line:AddChildToHorizontalBox(count_txt)
      pcall(function() count_slot:SetVerticalAlignment(VCENTER) end)
      hit:SetContent(line)
      row_card:SetContent(hit)
      row_size:SetContent(row_card)
      local rs_slot = view.list_vbox:AddChildToVerticalBox(row_size)
      pcall(function() rs_slot:SetPadding({ Bottom = 2 }) end)
      view.rows[#view.rows + 1] = {
        item = row.item, name = row.name, total = row.total,
        max_stack = row.max_stack or 1, hit = hit, card = row_card,
        base = base_color, flash = 0, last = base_color,
      }
    end
  end

  local function render_extractor(actor, keep_offset)
    local query = read_query()
    local list, free = mod.stock(actor, query)
    view.list = list or {}
    view.query = query
    if not keep_offset then view.offset = 0 end
    view.ext_title:SetText(FText(tr("ext_title_free", free or 0)))
    render_window()
  end

  local function apply_lang()
    local lang = get_lang()
    if view.lang == lang then return end
    view.lang = lang
    view.store_text:SetText(FText(tr("btn_store")))
    view.tidy_text:SetText(FText(tr("btn_tidy")))
    view.send_all_text:SetText(FText(tr("btn_take_all")))
    view.refresh_text:SetText(FText(tr("btn_refresh")))
    view.auto_store_text:SetText(FText(tr("opt_auto_store")))
    view.include_hotbar_text:SetText(FText(tr("opt_hotbar")))
    for i, mode in ipairs(MODES) do view.mode_texts[i]:SetText(FText(tr(mode[2]))) end
    pcall(function() view.search:SetHintText(FText(tr("search_hint"))) end)
    pcall(function() view.qty:SetHintText(FText(tr("qty_hint"))) end)
    view.qty_ok_text:SetText(FText(tr("btn_pull")))
    view.qty_cancel_text:SetText(FText(tr("btn_cancel")))
    view.hint_labels.pull1:SetText(FText(tr("hint_pull_1")))
    view.hint_labels.stack:SetText(FText(tr("hint_stack")))
    view.hint_labels.qty:SetText(FText(tr("hint_qty")))
    view.hint_labels.all:SetText(FText(tr("hint_all")))
  end

  local function show(key)
    local raw = key and settings.modes[key]
    local selected = (raw and raw ~= "butler") and raw or "default"
    for i, mode in ipairs(MODES) do view.modes[i]:SetIsChecked(mode[1] == selected) end
    view.mix:SetIsChecked(settings.mix)
    view.mix_text:SetText(FText(tr(settings.mix and "opt_mix_on" or "opt_mix_off")))
    view.auto_store:SetIsChecked(settings.auto_store)
    view.include_hotbar:SetIsChecked(settings.include_hotbar == true)
    local summary = tr("save_first")
    if key then
      for _, mode in ipairs(MODES) do
        if mode[1] == selected then summary = tr(mode[3]) end
      end
    end
    view.summary:SetText(FText(summary))
  end

  local function tick()
    if not (valid(panel) and view and valid(view.root) and valid(view.root:GetParent())) then
      view = nil
      wait = wait - 1
      if wait > 0 then return end
      wait = 80 -- procurar a janela a cada ~2 s, não a cada volta
      panel = FindFirstOf(PANEL)
      if not valid(panel) then return end
      view = build()
      mod.log("controles adicionados à janela de baú")
    end

    local actor, class = open_chest()
    local butler = actor and mod.is_butler(actor) or false
    trace(class, butler)
    local address = actor and actor:GetAddress()
    if address ~= view.address then
      if not actor and view.last_butler and valid(view.last_actor) and settings.auto_store then
        mod.store(view.last_actor)
      end
      view.address = address
      view.last_actor = actor
      view.last_butler = butler
      if not actor then
        set_vanilla_options(true)
        set_footer_mode(false)
        view.root:SetVisibility(COLLAPSED)
        return
      end
      local near = (not butler) and mod.near_butler(actor) or false
      apply_lang()
      sync_layout(butler, near)
      view.store:SetIsChecked(false)
      view.tidy:SetIsChecked(false)
      view.send_all:SetIsChecked(false)
      view.refresh:SetIsChecked(false)
      view.scroll_up:SetIsChecked(false)
      view.scroll_down:SetIsChecked(false)
      view.key = mod.chest_key(actor)
      show(view.key)
      if butler then render_extractor(actor) end
      return
    end
    if not actor then return end

    local key = mod.chest_key(actor)
    if key ~= view.key then
      view.key = key
      local now_butler = mod.is_butler(actor)
      local now_near = (not now_butler) and mod.near_butler(actor) or false
      view.last_butler = now_butler
      sync_layout(now_butler, now_near)
      show(key)
      if now_butler then render_extractor(actor) end
      return
    end

    if view.butler then
      for _, w in ipairs(view.vanilla_inputs or {}) do
        if valid(w) then
          local ok_v, vis = pcall(function() return w:GetVisibility() end)
          if ok_v and vis ~= COLLAPSED then set_footer_mode(true); break end
        end
      end
      for _, w in ipairs(view.vanilla_options or {}) do
        if valid(w) then
          local ok_v, vis = pcall(function() return w:GetVisibility() end)
          if ok_v and vis ~= COLLAPSED then set_vanilla_options(false); break end
        end
      end
      local function on_done()
        if view and view.butler then render_extractor(actor, true) end
      end
      if view.store:IsChecked() then
        view.store:SetIsChecked(false)
        if view.buttons[view.store] then view.buttons[view.store].flash = 4 end
        mod.store(actor, on_done)
      end
      if view.tidy:IsChecked() then
        view.tidy:SetIsChecked(false)
        if view.buttons[view.tidy] then view.buttons[view.tidy].flash = 4 end
        mod.tidy(actor, on_done)
      end
      if view.send_all:IsChecked() then
        view.send_all:SetIsChecked(false)
        if view.buttons[view.send_all] then view.buttons[view.send_all].flash = 4 end
        mod.send_all(actor, on_done)
      end
      if view.refresh:IsChecked() then
        view.refresh:SetIsChecked(false)
        if view.buttons[view.refresh] then view.buttons[view.refresh].flash = 4 end
        render_extractor(actor, true)
      end
      if read_query() ~= view.query then
        render_extractor(actor, false)
      end
      if view.qty_ok:IsChecked() then
        view.qty_ok:SetIsChecked(false)
        if view.buttons[view.qty_ok] then view.buttons[view.qty_ok].flash = 4 end
        local target_item = view.pending_qty_item
        view.pending_qty_item = nil
        view.qty_bar:SetVisibility(COLLAPSED)
        if target_item then mod.pull(actor, target_item, read_qty(), on_done) end
      end
      if view.qty_cancel:IsChecked() then
        view.qty_cancel:SetIsChecked(false)
        if view.buttons[view.qty_cancel] then view.buttons[view.qty_cancel].flash = 4 end
        view.pending_qty_item = nil
        view.qty_bar:SetVisibility(COLLAPSED)
      end
      local rmb, shift, wheel, os_rmb = false, false, 0, false
      if mod.input_state then rmb, shift, wheel, os_rmb = mod.input_state() end
      if view.scroll_up:IsChecked() then
        view.scroll_up:SetIsChecked(false)
        if view.buttons[view.scroll_up] then view.buttons[view.scroll_up].flash = 4 end
        view.offset = math.max(0, view.offset - 1)
        render_window()
      end
      if view.scroll_down:IsChecked() then
        view.scroll_down:SetIsChecked(false)
        if view.buttons[view.scroll_down] then view.buttons[view.scroll_down].flash = 4 end
        view.offset = view.offset + 1
        render_window()
      end
      local max_off = math.max(0, #view.list - VISIBLE_ROWS)
      if max_off > 0 then
        local ok_s, sv = pcall(function() return view.slider:GetValue() end)
        if ok_s and type(sv) == "number" and math.abs(sv - view.slider_val) > 0.001 then
          view.slider_val = sv
          local want_off = math.max(0, math.min(max_off, math.floor((1.0 - sv) * max_off + 0.5)))
          if want_off ~= view.offset then
            view.offset = want_off
            render_window(true)
          end
        end
      end
      if wheel ~= 0 then
        local ok_h, hov = pcall(function() return view.extractor:IsHovered() or view.list_vbox:IsHovered() end)
        if ok_h and hov then
          local next_off = math.max(0, math.min(max_off, view.offset - wheel))
          if next_off ~= view.offset then
            view.offset = next_off
            render_window()
          end
        end
      end
      local rmb_click = os_rmb or (rmb and not view.rmb_was_down)
      view.rmb_was_down = rmb
      for _, r in ipairs(view.rows) do
        local ok_rh, rhov = pcall(function() return r.card:IsHovered() or r.hit:IsHovered() end)
        local hov = ok_rh and rhov
        if r.hit:IsChecked() then
          r.hit:SetIsChecked(false)
          r.flash = 4
          mod.pull(actor, r.item, shift and r.max_stack or 1, on_done)
          break
        end
        if rmb_click and hov then
          r.flash = 4
          if shift then
            mod.pull(actor, r.item, r.total, on_done)
          else
            view.pending_qty_item = r.item
            view.qty_label:SetText(FText(tr("qty_pull_item", r.name)))
            view.qty_bar:SetVisibility(VISIBLE)
          end
          break
        end
        if r.flash > 0 then r.flash = r.flash - 1 end
        local want_c = (r.flash > 0 and ROW_CLICK) or (hov and ROW_HOVER) or r.base
        if want_c ~= r.last then
          r.last = want_c
          pcall(function() r.card:SetBrushColor(want_c) end)
        end
      end
      for _, b in pairs(view.buttons) do
        if b.flash > 0 then b.flash = b.flash - 1 end
        local ok_bh, bhov = pcall(function() return b.border:IsHovered() or b.box:IsHovered() end)
        local want_b = (b.flash > 0 and BTN_CLICK) or ((ok_bh and bhov) and b.hover) or b.base
        if want_b ~= b.last then
          b.last = want_b
          pcall(function() b.border:SetBrushColor(want_b) end)
        end
      end
      local changed = view.mix:IsChecked() ~= settings.mix
      if changed then settings.mix = not settings.mix end
      if view.auto_store:IsChecked() ~= settings.auto_store then
        settings.auto_store = not settings.auto_store
        changed = true
      end
      if view.include_hotbar:IsChecked() ~= settings.include_hotbar then
        settings.include_hotbar = not settings.include_hotbar
        changed = true
      end
      if changed then
        mod.save()
        show(view.key)
      end
      return
    end
    if not view.near then return end
    local changed = false
    if key then
      local selected = settings.modes[key] or "default"
      for i, mode in ipairs(MODES) do
        -- Marcar outro troca o filtro; desmarcar o atual não faz nada (show() remarca).
        local checked = view.modes[i]:IsChecked()
        if checked and mode[1] ~= selected then
          settings.modes[key] = mode[1] ~= "default" and mode[1] or nil
          changed = true
          break
        elseif not checked and mode[1] == selected then
          view.modes[i]:SetIsChecked(true)
        end
      end
    else
      -- Sem identificador não há onde salvar: não deixar um filtro parecer ativo.
      for i = 2, #MODES do
        if view.modes[i]:IsChecked() then
          show(nil)
          break
        end
      end
    end
    if changed then
      mod.save()
      show(key)
    end
  end

  LoopInGameThreadWithDelay(25, function()
    local ok, err = pcall(tick)
    if not ok and tostring(err) ~= last_error then
      last_error = tostring(err)
      mod.log("interface: " .. last_error)
    end
  end)
end
