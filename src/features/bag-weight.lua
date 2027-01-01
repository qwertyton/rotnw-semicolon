BRTNW.Define("bag_weight", function(F)
  local k_ViewDepthUnit = 50
  local k_RulesId = 1
  local k_ItemsShown = 8
  local TEXT = {
    title = "Weight",
    rules = "Rules",
    equipped = "Equipped",
    other = "Not accounted",
    shadow = "Shadow ",
    empty = "Nothing in this bag weighs anything",
    recycle = "Recycle",
    recycleAsk = "Recycle {0}?",
    dismantle = "Dismantle",
    normalOnly = "Recycle/Dismantle: normal bag only",
    lose = "Lose %d to get under %d%%",
    room = "%d left before %d%%"
  }

  local M = {}
  BRTNW.BagWeight = M

  local function safe(label, fn, ...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then
      BRTNW.Log("BAG_WEIGHT " .. tostring(label) .. " " .. tostring(err))
    end
    return ok
  end

  local function typeName(itemType)
    local cfg = ItemTypeConfig[itemType]
    local name = cfg and cfg.ItemTypeName or tostring(itemType)
    if ShadowModel:IsShadowEquip(itemType) then
      return TEXT.shadow .. name
    end
    return name
  end

  function M.Dismantlable(itemData)
    if BagMainModel:GetBagMainComponentType() ~= CONST.BagMain.BagComponentType.None then
      return false
    end
    if not ItemDecomposeController:IsUnlock() or nil == itemData.pbItem then
      return false
    end
    return true == ItemDecomposeModel:ItemDecomposeIsShow(itemData.pbItem)
  end

  function M.Dismantle(itemData)
    local common = BagTipsModel:GetCommonItemData(CONST.BagTips.BagTipsEnum.Bag, itemData.item_id, itemData)
    common.num = itemData.item_count or 1
    ItemDecomposeController:OpenTipsDecomposeView(common)
  end

  function M.Recyclable(itemData)
    if BagMainModel:GetBagMainComponentType() ~= CONST.BagMain.BagComponentType.None then
      return false
    end
    local cfg = ItemConfig[itemData.item_id]
    if nil == cfg or -1 == cfg.Price then
      return false
    end
    local stunt = itemData.GetStuntData and itemData:GetStuntData()
    if nil ~= stunt and true == stunt:GetIsPlayerProtect() then
      return false
    end
    return BagMainModel:GetItemNotEnoughCondition(itemData) ~= CONST.BagMain.ItemSellNotEnoughCondition.Card
  end

  function M.WarnLine(current, max)
    local pct = GameSettings.MaxLoadwarningPercentage / 100
    local below = math.ceil(max * pct / 100) - 1
    if current * 100 >= max * pct then
      return current - below, pct
    end
    return below - current, pct
  end

  local TipsView
  local function tipsView()
    if nil == TipsView then
      require("MainGame/UI/Module/BagTips/View/BagTipsView")
    end
    if nil == TipsView then
      error("BagTipsView not loaded")
    end
    return TipsView
  end

  function M.Recycle(itemData)
    local view = tipsView()
    local common = BagTipsModel:GetCommonItemData(CONST.BagTips.BagTipsEnum.Bag, itemData.item_id, itemData)
    common.num = itemData.item_count or 1
    local proxy = setmetatable({slotCommonItemData = {commonItem = common}, Close = function() end}, {__index = view})
    if common.num > 1 then
      view.OnSellEvent(proxy)
      return
    end
    local cfg = ItemConfig[itemData.item_id]
    PopupController:ShowPopup(StringUtil.Format(TEXT.recycleAsk, tostring(cfg and cfg.Name or "")), nil, function()
      view.OnSellEvent(proxy)
    end)
  end

  local function addItem(groups, key, name, itemData, count)
    local cfg = ItemConfig[itemData.item_id]
    local each = cfg and cfg.WeightValue or 0
    if each <= 0 or count <= 0 then
      return 0
    end
    local group = groups[key]
    if nil == group then
      group = {key = key, name = name, weight = 0, count = 0, items = {}}
      groups[key] = group
    end
    local weight = each * count
    group.weight = group.weight + weight
    group.count = group.count + count
    group.items[#group.items + 1] = {name = cfg.Name, count = count, weight = weight, itemData = itemData,
      dismantlable = "equipped" ~= key and M.Dismantlable(itemData)}
    local entry = group.items[#group.items]
    entry.recyclable = "equipped" ~= key and not entry.dismantlable and M.Recyclable(itemData)
    return weight
  end

  function M.Breakdown(bagType)
    local groups, sum = {}, 0
    for _, itemData in ipairs(BagMainModel:GetBagItems(bagType) or {}) do
      local cfg = ItemConfig[itemData.item_id]
      if nil ~= cfg then
        sum = sum + addItem(groups, cfg.ItemType, typeName(cfg.ItemType), itemData, itemData.item_count or 1)
      end
    end
    if bagType == CONST.Bag.BagType.MainBag then
      local seen = {}
      for _, itemData in pairs(BagMainModel:GetSlotInfo() or {}) do
        if nil ~= itemData and nil ~= itemData.item_id and not seen[itemData.uuid] then
          seen[itemData.uuid] = true
          sum = sum + addItem(groups, "equipped", TEXT.equipped, itemData, 1)
        end
      end
    end
    local list = {}
    for _, group in pairs(groups) do
      table.sort(group.items, function(a, b)
        return a.weight > b.weight
      end)
      if bagType ~= CONST.Bag.BagType.MainBag then
        for _, entry in ipairs(group.items) do
          entry.recyclable = false
          entry.dismantlable = false
        end
      end
      list[#list + 1] = group
    end
    table.sort(list, function(a, b)
      return a.weight > b.weight
    end)
    local current = BagMainModel:GetWeight(bagType) or 0
    return {groups = list, sum = sum, current = current, max = BagMainModel:GetCurMaxWeight(bagType) or 0,
      other = current - sum}
  end

  local C = {}
  local function palette()
    if nil ~= C.white then
      return
    end
    C.white = Color.New(1, 1, 1, 1)
    C.soft = Color.New(1, 1, 1, 0.7)
    C.row = Color.New(1, 1, 1, 0.08)
    C.bar = Color.New(0.42, 0.53, 0.87, 0.55)
    C.accent = Color.New(0.42, 0.53, 0.87, 1)
    C.warn = Color.New(0.98, 0.46, 0.46, 1)
    C.dim = Color.New(0, 0, 0, 0.55)
    C.navy = Color.New(0.16, 0.2, 0.33, 1)
  end

  local function kit(owner, font, layer)
    palette()
    local K = {}
    local Core = SGEngine.Core.ForLuaUtility
    K.Core = Core
    K.rectType = typeof(UnityEngine.RectTransform)
    K.textType = typeof(SGEngine.UI.SGText)
    K.shapeType = typeof(SGEngine.UI.SGRoundedRect)
    K.buttonType = typeof(SGEngine.UI.SGButton)
    K.TextAnchor = UnityEngine.TextAnchor

    function K.node(name, parent)
      local go = UnityEngine.GameObject.New(name)
      go.layer = layer
      local rect = Core.GetOrAddComponent(go, K.rectType)
      CommonUtil.ResetTransform(go.transform, parent)
      return go, rect
    end

    function K.centered(rect, width, height)
      rect.anchorMin = Vector2.New(0.5, 0.5)
      rect.anchorMax = Vector2.New(0.5, 0.5)
      rect.pivot = Vector2.New(0.5, 0.5)
      rect.sizeDelta = Vector2.New(width, height)
      rect.anchoredPosition = Vector2.New(0, 0)
    end

    function K.click(go, onClick)
      owner:AddButtonListener(Core.GetOrAddComponent(go, K.buttonType), function()
        if nil ~= onClick then
          safe("click", onClick)
        end
      end)
    end

    function K.scroll(parent, x, y, width, height)
      local viewportGo, viewportRect = K.node("List", parent)
      viewportRect.anchorMin = Vector2.New(0, 1)
      viewportRect.anchorMax = Vector2.New(0, 1)
      viewportRect.pivot = Vector2.New(0, 1)
      viewportRect.sizeDelta = Vector2.New(width, height)
      viewportRect.anchoredPosition = Vector2.New(x, -y)
      local maskType = System.Type.GetType("UnityEngine.UI.RectMask2D, UnityEngine.UI")
      if nil ~= maskType then
        Core.GetOrAddComponent(viewportGo, maskType)
      end
      local viewportImage = Core.GetOrAddComponent(viewportGo, typeof(SGEngine.UI.SGImage))
      viewportImage.IsEmpty = true
      viewportImage.raycastTarget = true
      local contentGo, contentRect = K.node("Content", viewportGo.transform)
      contentRect.anchorMin = Vector2.New(0, 1)
      contentRect.anchorMax = Vector2.New(1, 1)
      contentRect.pivot = Vector2.New(0.5, 1)
      contentRect.sizeDelta = Vector2.New(0, 0)
      local scroll = Core.GetOrAddComponent(viewportGo, typeof(UnityEngine.UI.ScrollRect))
      scroll.viewport = viewportRect
      scroll.content = contentRect
      scroll.horizontal = false
      scroll.vertical = true
      return contentGo, contentRect, scroll
    end

    function K.layer(parent)
      local L = {parent = parent, pools = {}, used = {}}

      function L:make(kind)
        local go, rect = K.node("BRTNW_BagWeight_" .. kind, self.parent)
        rect.anchorMin = Vector2.New(0, 1)
        rect.anchorMax = Vector2.New(0, 1)
        rect.pivot = Vector2.New(0, 1)
        local w = {go = go, rect = rect}
        if "box" == kind then
          w.shape = Core.GetOrAddComponent(go, K.shapeType)
          K.click(go, function()
            if nil ~= w.onClick then
              w.onClick()
            end
          end)
        else
          w.text = Core.GetOrAddComponent(go, K.textType)
          w.text.localizationKey = 2147483646
          w.text.font = font
          w.text.supportRichText = true
          w.text.raycastTarget = false
          w.text.resizeTextForBestFit = true
        end
        return w
      end

      function L:take(kind)
        self.used[kind] = (self.used[kind] or 0) + 1
        self.pools[kind] = self.pools[kind] or {}
        local w = self.pools[kind][self.used[kind]]
        if nil == w then
          w = self:make(kind)
          self.pools[kind][self.used[kind]] = w
        end
        w.go:SetActive(true)
        w.go.transform:SetAsLastSibling()
        return w
      end

      function L:begin()
        self.used = {}
      end

      function L:finish()
        for kind, list in pairs(self.pools) do
          for i = (self.used[kind] or 0) + 1, #list do
            list[i].go:SetActive(false)
            list[i].onClick = nil
          end
        end
      end

      local function at(w, x, y, width, height)
        w.rect.sizeDelta = Vector2.New(width, height)
        w.rect.anchoredPosition = Vector2.New(x, -y)
        return w
      end

      function L:box(x, y, width, height, color, onClick)
        local w = at(self:take("box"), x, y, width, height)
        w.shape.color = color
        w.shape.raycastTarget = nil ~= onClick
        w.onClick = onClick
        return w
      end

      function L:label(x, y, width, height, str, size, color, align)
        local w = at(self:take("text"), x, y, width, height)
        w.text.text = str or ""
        w.text.fontSize = size
        w.text.color = color or C.white
        w.text.alignment = align or K.TextAnchor.MiddleLeft
        w.text.resizeTextMinSize = math.floor(size * 0.55)
        w.text.resizeTextMaxSize = size
        return w
      end

      return L
    end

    return K
  end

  local function percent(part, whole)
    if whole <= 0 then
      return "0%"
    end
    return string.format("%d%%", math.floor(part * 100 / whole + 0.5))
  end

  local function openRules()
    UIManager.OpenUI(Window.RoleDescView, nil, k_RulesId)
  end

  local ui
  local W, H = 1100, 900

  local function buildPanel()
    local K = ui.kit
    local p = {open = {}}
    local root, rootRect = K.node("BRTNW_BagWeightPanel", ui.canvas.transform)
    K.centered(rootRect, 0, 0)
    local raycasterType = System.Type.GetType("SGEngine.UI.SGGraphicRaycaster, Assembly-CSharp")
    if nil == raycasterType then
      error("SGGraphicRaycaster type not found")
    end
    p.canvas = K.Core.GetOrAddComponent(root, typeof(UnityEngine.Canvas))
    p.canvas.overrideSorting = true
    K.Core.GetOrAddComponent(root, raycasterType)
    local dimGo, dimRect = K.node("Dim", root.transform)
    K.centered(dimRect, 6000, 4000)
    local dim = K.Core.GetOrAddComponent(dimGo, K.shapeType)
    dim.color = C.dim
    dim.raycastTarget = true
    K.click(dimGo, function()
      p.close()
    end)
    local frameGo, frameRect = K.node("Window", root.transform)
    K.centered(frameRect, W, H)
    local frame = K.Core.GetOrAddComponent(frameGo, K.shapeType)
    frame.color = C.navy
    frame.raycastTarget = true
    K.click(frameGo)
    p.root = root
    p.chrome = K.layer(frameGo.transform)
    local contentGo, contentRect, scroll = K.scroll(frameGo.transform, 40, 190, W - 80, H - 230)
    p.list = K.layer(contentGo.transform)
    p.contentRect, p.scroll = contentRect, scroll

    function p.close()
      root:SetActive(false)
    end

    function p.draw()
      local data = M.Breakdown(p.bagType)
      local L, R = p.chrome, p.list
      local TA = K.TextAnchor
      local width = W - 80
      L:begin()
      L:label(40, 24, 400, 70, TEXT.title, 40, C.white)
      L:box(W - 300, 24, 170, 70, C.row, function()
        p.close()
        openRules()
      end)
      L:label(W - 300, 24, 170, 70, TEXT.rules, 30, C.white, TA.MiddleCenter)
      L:box(W - 110, 24, 70, 70, C.row, function()
        p.close()
      end)
      L:label(W - 110, 24, 70, 70, "X", 36, C.white, TA.MiddleCenter)
      local warn = data.max > 0 and data.current * 100 >= data.max * GameSettings.MaxLoadwarningPercentage / 100
      L:label(40, 104, width * 0.5, 64, string.format("%d / %d  (%s)", data.current, data.max, percent(data.current, data.max)),
        36, warn and C.warn or C.white)
      if data.max > 0 then
        local amount, pct = M.WarnLine(data.current, data.max)
        L:label(40 + width * 0.5, 104, width * 0.5, 64, string.format(warn and TEXT.lose or TEXT.room, amount, pct),
          30, warn and C.warn or C.soft, TA.MiddleRight)
      end
      L:finish()
      R:begin()
      local y = 0
      local rowH, subH = 64, 48
      local mode = BagMainModel:GetBagMainComponentType()
      if p.bagType == CONST.Bag.BagType.MainBag and mode ~= CONST.BagMain.BagComponentType.None then
        R:label(0, y, width, 48, TEXT.normalOnly, 26, C.soft)
        y = y + 56
      end
      local total = math.max(data.current, data.sum)
      if 0 == #data.groups then
        R:label(0, y, width, rowH, TEXT.empty, 28, C.soft)
        y = y + rowH
      end
      for _, group in ipairs(data.groups) do
        local key = group.key
        R:box(0, y, width, rowH, C.row, function()
          p.open[key] = not p.open[key] or nil
          p.draw()
        end)
        if total > 0 then
          R:box(0, y, math.max(8, width * group.weight / total), rowH, C.bar)
        end
        R:label(20, y, width * 0.6, rowH, group.name, 30, C.white)
        R:label(width * 0.6, y, width * 0.4 - 20, rowH, string.format("%d  (%s)", group.weight, percent(group.weight, total)),
          30, C.white, TA.MiddleRight)
        y = y + rowH + 6
        if p.open[key] then
          local nameX = 60
          for i, entry in ipairs(group.items) do
            if i > k_ItemsShown then
              break
            end
            if entry.dismantlable or entry.recyclable then
              nameX = 160
            end
          end
          for i, entry in ipairs(group.items) do
            if i > k_ItemsShown then
              break
            end
            local itemData = entry.itemData
            if entry.dismantlable then
              R:box(0, y + 4, 140, subH - 8, C.accent, function()
                M.Dismantle(itemData)
              end)
              R:label(0, y + 4, 140, subH - 8, TEXT.dismantle, 24, C.white, TA.MiddleCenter)
            end
            if entry.recyclable then
              R:box(0, y + 4, 140, subH - 8, C.accent, function()
                M.Recycle(itemData)
              end)
              R:label(0, y + 4, 140, subH - 8, TEXT.recycle, 24, C.white, TA.MiddleCenter)
            end
            R:label(nameX, y, width * 0.75 - nameX, subH, string.format("%s  x%d", entry.name or "?", entry.count), 26, C.soft)
            R:label(width * 0.75, y, width * 0.25 - 20, subH, tostring(entry.weight), 26, C.soft, TA.MiddleRight)
            y = y + subH
          end
          y = y + 8
        end
      end
      if 0 ~= data.other then
        R:box(0, y, width, rowH, C.row)
        R:label(20, y, width * 0.6, rowH, TEXT.other, 30, C.soft)
        R:label(width * 0.6, y, width * 0.4 - 20, rowH, tostring(data.other), 30, C.soft, TA.MiddleRight)
        y = y + rowH + 6
      end
      R:finish()
      p.contentRect.sizeDelta = Vector2.New(0, y + 20)
    end

    root:SetActive(false)
    return p
  end

  local listening = false
  local function listen()
    if listening then
      return
    end
    listening = true
    Dispatcher.AddEventListener(EventDefine.OnBagWeightChangeEvent, function()
      if F.enabled and nil ~= ui and nil ~= ui.panel and not is_nil(ui.panel.root) and ui.panel.root.activeSelf then
        safe("redraw", ui.panel.draw)
      end
    end)
  end

  local function ensureUi(view)
    if nil ~= ui and ui.view == view then
      return ui
    end
    local canvas = view.weightRuleDesc.gameObject:GetComponentInParent(typeof(UnityEngine.Canvas))
    local font = view.weightNum and view.weightNum.font
    if nil == canvas or nil == font then
      error("bag view layout changed")
    end
    ui = {view = view, canvas = canvas, canvasRect = canvas:GetComponent(typeof(UnityEngine.RectTransform))}
    ui.kit = kit(view, font, canvas.gameObject.layer)
    return ui
  end

  function M.OpenPanel(view)
    ensureUi(view)
    if nil == ui.panel or is_nil(ui.panel.root) then
      ui.panel = buildPanel()
    end
    local p = ui.panel
    p.canvas.overrideSorting = true
    p.canvas.sortingOrder = view:GetSortingOrder() + k_ViewDepthUnit - 1
    listen()
    p.bagType = view:GetCurChooseBag()
    p.open = {}
    p.root:SetActive(true)
    p.root.transform:SetAsLastSibling()
    local size = ui.canvasRect.rect
    if size.width > 0 and size.height > 0 then
      local scale = math.min(1, (size.width - 40) / W, (size.height - 40) / H)
      p.root.transform:SetLocalScale(scale, scale, scale)
    end
    p.scroll:StopMovement()
    p.contentRect.anchoredPosition = Vector2.New(0, 0)
    p.draw()
  end

  local function hidePanel()
    if nil ~= ui and nil ~= ui.panel and not is_nil(ui.panel.root) then
      ui.panel.root:SetActive(false)
    end
  end

  function M.Attach(view)
    ensureUi(view)
    if nil ~= ui.button and not is_nil(ui.button) then
      ui.button:SetActive(F.enabled)
      return ui.button
    end
    local K = ui.kit
    local boxRect = view.weightRuleDesc.gameObject:GetComponent(K.rectType)
    local addRect = view.weightAdd and view.weightAdd.gameObject:GetComponent(K.rectType)
    if nil == boxRect or nil == addRect or boxRect.parent ~= addRect.parent then
      error("bag weight layout changed")
    end
    local boxRight = boxRect.anchoredPosition.x + boxRect.sizeDelta.x * (1 - boxRect.pivot.x)
    local addLeft = addRect.anchoredPosition.x - addRect.sizeDelta.x * addRect.pivot.x
    local overlap = math.max(0, boxRight - addLeft)
    local go, rect = K.node("BRTNW_BagWeightButton", view.weightRuleDesc.transform)
    rect.anchorMin = Vector2.New(0, 0)
    rect.anchorMax = Vector2.New(1, 1)
    rect.pivot = Vector2.New(0, 0.5)
    rect.sizeDelta = Vector2.New(-overlap, 0)
    rect.anchoredPosition = Vector2.New(0, 0)
    M.trim = overlap
    local image = K.Core.GetOrAddComponent(go, typeof(SGEngine.UI.SGImage))
    image.IsEmpty = true
    image.raycastTarget = true
    view:AddButtonListener(K.Core.GetOrAddComponent(go, K.buttonType), function()
      if F.enabled and not safe("open", M.OpenPanel, view) then
        hidePanel()
      end
    end)
    ui.button = go
    go:SetActive(F.enabled)
    return go
  end

  function M.Button()
    return ui and ui.button
  end

  function M.PanelCanvas()
    return ui and ui.panel and ui.panel.canvas
  end

  F:OnModule("MainGame/UI/Module/ItemDecompose/Controller/ItemDecomposeController", function(Controller)
    F:Expect(Controller.OpenTipsDecomposeView, "OpenTipsDecomposeView")
    F:Expect(Controller.IsUnlock, "IsUnlock")
  end)

  F:OnModule("MainGame/UI/Module/ItemDecompose/Model/ItemDecomposeModel", function(Model)
    F:Expect(Model.ItemDecomposeIsShow, "ItemDecomposeIsShow")
  end)

  F:OnModule("MainGame/UI/Module/BagTips/View/BagTipsView", function(View)
    F:Expect(View.OnSellEvent, "OnSellEvent")
    F:Expect(View.CheckRefineSell, "CheckRefineSell")
    TipsView = View
  end)

  F:OnModule("MainGame/UI/Module/BagMain/View/BagMainView", function(View)
    F:After(View, "BindEvent", function(results, self)
      safe("attach", M.Attach, self)
    end)
    F:After(View, "OnClose", function()
      hidePanel()
    end, {always = true})
    F:After(View, "SetSortingOrder", function(results, self, value)
      if nil ~= ui and ui.view == self and nil ~= ui.panel and not is_nil(ui.panel.root) then
        ui.panel.canvas.overrideSorting = true
        ui.panel.canvas.sortingOrder = self:GetSortingOrder() + k_ViewDepthUnit - 1
      end
    end, {always = true})
  end)

  F:OnToggle(function(enabled)
    if not enabled then
      hidePanel()
    end
    if nil ~= ui and nil ~= ui.button and not is_nil(ui.button) then
      ui.button:SetActive(enabled)
    elseif enabled then
      local view = UIManager.GetUI(Window.BagMainView)
      if nil ~= view and nil ~= view.weightRuleDesc then
        safe("attach", M.Attach, view)
      end
    end
  end)
end)
