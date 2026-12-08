--[[
 * Luapad hex view
 * Byte level editor that borrows the look of the active DLuapadEditor:
 * Hack fonts, highlight colors, gutter, current line, selection and caret
 * Works as an overlay on top of a tab or inside the hex side panel
 * Keeps its own byte buffer because the text view turns "\r\n" and "\r" into "\n"
]]

if (SERVER) then
  return
end

local GUT  = 9                 -- Gutter cells: 8 offset digits and one spare, like the editor
local BPRS = {16, 8, 4}        -- Bytes per row. The widest that fits is used
local PRN  = {L = 32, H = 126} -- Printable range. Everything else is drawn as "."

-- Highlight keys used to color the byte classes
local CLASS = {Zero = "code.comment", Ctrl = "code.number", Text = "code.none"}

local function isCtrl () return input.IsKeyDown(KEY_LCONTROL) or input.IsKeyDown(KEY_RCONTROL) end
local function isAlt  () return input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT) end
local function isShift() return input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT) end

local function getClass(vB)
  if(vB == 0) then return "Zero" end
  if(vB < PRN.L or vB > PRN.H) then return "Ctrl" end
  return "Text"
end

local function getGlyph(vB)
  return ((vB < PRN.L or vB > PRN.H) and "." or string.char(vB))
end

local PANEL = {}

function PANEL:Init()
  self.Bytes    = {}      -- Buffer: 1-based array of 0..255
  self.Caret    = 1       -- Byte index. #Bytes + 1 is the append position
  self.Anchor   = nil     -- Selection anchor. Caret and anchor are byte boundaries
  self.Nibble   = 0       -- 0 = high nibble, 1 = low nibble
  self.Pane     = "hex"   -- Where typing goes: "hex" or "asc"
  self.Insert   = false   -- Overwrite by default. Insert key toggles
  self.Modified = false
  self.Overlay  = false   -- True when covering the editor of a tab
  self.Top      = 0       -- First visible row (0-based)
  self.BPR      = 16      -- Bytes per row, updated by the layout
  self.GAP      = 8       -- Extra space before this column
  self.Blink    = RealTime()
  self.CharW, self.LineH = 8, 16 -- Replaced by the Hack cell size of the editor

  self.Scroll = vgui.Create("DVScrollBar", self)
  self.Scroll:SetWide(16)
  self.Scroll:Dock(RIGHT)

  -- Hidden text entry, same trick as the editor: panels get key codes, not characters
  self.Input = vgui.Create("DTextEntry", self)
  self.Input:SetMultiline(true)
  self.Input:SetAllowNonAsciiCharacters(true)
  self.Input:SetSize(0, 0)
  self.Input.OnTextChanged = function(pE) self:TextChanged(pE) end
  self.Input.OnKeyCodeTyped = function(pE, iK) return self:KeyTyped(iK) end
  self.Input.OnKeyCodePressed = function(pE, iK) return self:KeyPressed(iK) end
  self.Input.OnLoseFocus = function(pE) -- Tab must not move the focus away
    if(self.TabFocus) then self.TabFocus = nil; pE:RequestFocus() end
  end

  self:SetCursor("beam")
  self:UpdateFont()
end

--[[
 * The text area of the active tab. Provides the fonts and the highlight
 * Returns nil when no tab is open
]]
function PANEL:GetEditor()
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return nil end
  local pT = pS:GetActiveTab()
  if(not IsValid(pT)) then return nil end
  local pA = pT:GetTextArea()
  return (IsValid(pA) and pA or nil)
end

--[[
 * Returns the color and bold flag of a highlight key of the active tab
 * sK > Highlight key, for example "gui.background" or "code.none"
]]
function PANEL:GetColor(sK)
  local pE = self:GetEditor()
  if(not pE) then return nil end
  local tC = pE:GetTable().Highlight[sK]
  if(not tC) then return nil end
  return tC[1], tobool(tC[2])
end

-- Follow the Hack cell size of the editor. Ctrl + wheel changes it
function PANEL:UpdateFont()
  local pE = self:GetEditor()
  if(not pE) then return end
  local nW, nH = pE:GetFontSize()
  if(nW ~= self.CharW or nH ~= self.LineH) then
    self.CharW, self.LineH = nW, nH
    self:InvalidateLayout(true)
    self:ShowCaret()
  end
end

function PANEL:GetBase() return self.CharW * GUT + 6 end
function PANEL:GetRows() return math.floor(#self.Bytes / self.BPR) + 1 end
function PANEL:GetPageRows() return math.max(math.floor(self:GetTall() / self.LineH), 1) end

function PANEL:HexX(iC)
  return self:GetBase() + (iC * 3 + (iC >= self.GAP and 1 or 0)) * self.CharW
end

function PANEL:AscX(iC)
  return self:GetBase() + (self.BPR * 3 + 2 + iC) * self.CharW
end

function PANEL:PerformLayout(nW, nH)
  -- Pick the widest row that fits: hex, gap, separator and characters need 4 * B + 2 cells
  local nC = math.floor((nW - self.Scroll:GetWide() - self:GetBase()) / self.CharW) - 1
  local iB = BPRS[#BPRS]
  for iD = 1, #BPRS do
    if((BPRS[iD] * 4 + 2) <= nC) then iB = BPRS[iD]; break end
  end
  self.BPR, self.GAP = iB, (iB / 2)
  self.Scroll:SetUp(nH, self:GetRows() * self.LineH)
  self.Top = math.floor(-self.Scroll:GetOffset() / self.LineH)
end

function PANEL:OnVScroll(nOff)
  self.Top = math.floor(-nOff / self.LineH)
end

function PANEL:OnMouseWheeled(nD)
  local pE = self:GetEditor()
  if(pE and isCtrl()) then return pE:OnMouseWheeled(nD) end -- Font size, same as the editor
  self.Scroll:SetScroll(self.Scroll:GetScroll() - nD * 4 * self.LineH)
  return true
end

function PANEL:Think()
  self:UpdateFont()
  if(self.Overlay) then -- Cover the parent editor and keep the keyboard
    local pP = self:GetParent()
    if(IsValid(pP)) then
      local nW, nH = pP:GetSize()
      if(nW ~= self:GetWide() or nH ~= self:GetTall()) then
        self:SetPos(0, 0); self:SetSize(nW, nH)
      end
      local pT = pP.TextEntry -- The editor takes the focus on tab switches
      if(IsValid(pT) and pT:HasFocus()) then self.Input:RequestFocus() end
    end
  end
  if(self.Drag) then -- Mouse selection
    if(not input.IsMouseDown(MOUSE_LEFT)) then self:OnMouseReleased(MOUSE_LEFT); return end
    local iP = self:CellAt(self:CursorPos())
    if(iP and iP ~= self.DragCell) then self.DragMoved = true end
    if(iP and self.DragMoved and self.Anchor) then
      self:SetCaret((iP >= self.Anchor) and (iP + 1) or iP, 0)
    end
  end
end

function PANEL:SetBytes(sC)
  local tB, sC = {}, tostring(sC or "")
  for iI = 1, #sC, 4096 do -- Chunked to stay clear of the unpack limits
    local tP = {sC:byte(iI, math.min(iI + 4095, #sC))}
    for iJ = 1, #tP do tB[iI + iJ - 1] = tP[iJ] end
  end
  self.Bytes, self.Modified, self.Top, self.Anchor = tB, false, 0, nil
  self:SetCaret(1, 0)
  self:InvalidateLayout(true)
end

function PANEL:GetBytes()
  local tB, tO = self.Bytes, {}
  for iI = 1, #tB, 4096 do
    tO[#tO + 1] = string.char(unpack(tB, iI, math.min(iI + 4095, #tB)))
  end
  return table.concat(tO)
end

function PANEL:ShowCaret()
  local iR = math.floor((self.Caret - 1) / self.BPR)
  local nP = self:GetPageRows()
  if(iR < self.Top) then
    self.Scroll:SetScroll(iR * self.LineH)
  elseif(iR >= self.Top + nP) then
    self.Scroll:SetScroll((iR - nP + 1) * self.LineH)
  end
end

function PANEL:SetCaret(iP, iN)
  self.Caret  = math.Clamp(math.floor(iP), 1, #self.Bytes + 1)
  self.Nibble = (self.Caret > #self.Bytes) and 0 or (iN or 0)
  self.Blink  = RealTime()
  self:ShowCaret()
end

function PANEL:Changed()
  self.Modified = true
  self:InvalidateLayout(true) -- Row count may change, update the scroll first
  self:ShowCaret()
  if(self.OnChanged) then self:OnChanged() end
end

-- Selected bytes as an inclusive range or nil
function PANEL:GetRange()
  local iA, iC = self.Anchor, self.Caret
  if(not iA or iA == iC) then return nil end
  return math.min(iA, iC), (math.max(iA, iC) - 1)
end

function PANEL:SelectAll()
  self.Anchor = 1
  self:SetCaret(#self.Bytes + 1, 0)
end

function PANEL:DeleteRange()
  local iS, iE = self:GetRange()
  if(not iS) then return false end
  local tB, nD = self.Bytes, (iE - iS + 1)
  local nB = #tB
  for iI = iS, nB - nD do tB[iI] = tB[iI + nD] end
  for iI = nB, nB - nD + 1, -1 do tB[iI] = nil end
  self.Anchor = nil
  self:SetCaret(iS, 0)
  self:Changed()
  return true
end

-- Hex pane copies "DE AD BE EF", character pane copies the characters
function PANEL:CopyRange()
  local iS, iE = self:GetRange()
  if(not iS) then return false end
  local tO, tB, bH = {}, self.Bytes, (self.Pane == "hex")
  for iI = iS, iE do
    tO[#tO + 1] = (bH and ("%02X"):format(tB[iI]) or getGlyph(tB[iI]))
  end
  SetClipboardText(table.concat(tO, bH and " " or ""))
  return true
end

function PANEL:PutNibble(vN)
  local tB, iP = self.Bytes, self.Caret
  if(self.Nibble == 0 and (self.Insert or iP > #tB)) then table.insert(tB, iP, 0) end
  local vB = tB[iP]
  if(self.Nibble == 0) then
    tB[iP] = vN * 16 + vB % 16; self.Nibble = 1
  else
    tB[iP] = vB - vB % 16 + vN; self:SetCaret(iP + 1, 0)
  end
  self:Changed()
end

function PANEL:PutByte(vB)
  local tB, iP = self.Bytes, self.Caret
  if(self.Insert or iP > #tB) then table.insert(tB, iP, vB) else tB[iP] = vB end
  self:SetCaret(iP + 1, 0)
  self:Changed()
end

function PANEL:TypeText(sT)
  for iI = 1, #sT do
    local vB = sT:byte(iI)
    if(self.Pane == "hex") then -- Anything that is not a hex digit is skipped
      local vN = tonumber(string.char(vB), 16)
      if(vN) then self:PutNibble(vN) end
    elseif(vB >= PRN.L and vB <= PRN.H) then
      self:PutByte(vB)
    end
  end
end

-- Same rules as the editor: console key ignored, Ctrl only adds text with V
function PANEL:TextChanged(pE)
  local sT = pE:GetText(); pE:SetText("")
  if(sT == "") then return end
  if(input.IsKeyDown(KEY_BACKQUOTE) and luapad.ignoreconsoleopen) then return end
  if(isCtrl() and not isAlt() and not input.IsKeyDown(KEY_V)) then return end
  local iS = self:GetRange() -- Typing over a selection
  if(iS) then
    if(self.Insert) then self:DeleteRange()
    else self.Anchor = nil; self:SetCaret(iS, 0) end
  end
  self:TypeText(sT)
end

function PANEL:KeyPressed(iK)
  if(iK == KEY_F1) then
    luapad.About(); return true
  elseif(iK == KEY_F4 and isCtrl()) then
    luapad.CloseTabActive(); return true
  elseif(iK == KEY_F4 and isAlt()) then
    if(IsValid(luapad.Frame)) then luapad.Frame:Close() end; return true
  end
end

function PANEL:KeyTyped(iK)
  local bC, bA, bS = isCtrl(), isAlt(), isShift()
  self.Blink = RealTime()
  if(bC) then -- Editor shortcuts that make sense for bytes
    if(iK == KEY_S) then
      if(self.OnSave) then self:OnSave()
      elseif(bA) then luapad.SaveAsScript() else luapad.SaveScript() end
      return true
    elseif(iK == KEY_A) then
      self:SelectAll(); return true
    elseif(iK == KEY_C) then
      self:CopyRange(); return true
    elseif(iK == KEY_X) then
      if(self:CopyRange()) then self:DeleteRange() end; return true
    elseif(iK == KEY_O) then
      luapad.OpenScript(); return true
    elseif(iK == KEY_N) then
      luapad.NewTab(); return true
    elseif(iK == KEY_T) then
      luapad.RunScriptServer(); return true
    elseif(iK == KEY_G) then
      luapad.RunScriptClient(); return true
    elseif(iK == KEY_B) then
      luapad.RunScriptClient(); luapad.RunScriptServer(nil, true); return true
    end
  end
  if(bA) then return end
  local tB, iP, nB = self.Bytes, self.Caret, self.BPR
  local bH, nP = (self.Pane == "hex"), (self:GetPageRows() * nB)
  local iS = iP - (iP - 1) % nB -- Row start
  local function Move(iT, iN) -- Shift extends the selection like in the editor
    if(bS) then self.Anchor = (self.Anchor or self.Caret) else self.Anchor = nil end
    self:SetCaret(iT, iN)
  end
  if(iK == KEY_LEFT) then
    if(not bS and bH and self.Nibble == 1) then self.Nibble, self.Anchor = 0, nil
    elseif(iP > 1) then Move(iP - 1, (bH and not bS) and 1 or 0) end
  elseif(iK == KEY_RIGHT) then
    if(not bS and bH and self.Nibble == 0 and iP <= #tB) then self.Nibble, self.Anchor = 1, nil
    else Move(iP + 1, 0) end
  elseif(iK == KEY_UP) then
    if(iP > nB) then Move(iP - nB, self.Nibble) end
  elseif(iK == KEY_DOWN) then
    Move(iP + nB, self.Nibble)
  elseif(iK == KEY_PAGEUP) then
    Move(math.max(iP - nP, 1), self.Nibble)
  elseif(iK == KEY_PAGEDOWN) then
    Move(iP + nP, self.Nibble)
  elseif(iK == KEY_HOME) then
    Move(bC and 1 or iS, 0)
  elseif(iK == KEY_END) then
    Move(bC and (#tB + 1) or math.min(iS + nB - 1, #tB + 1), 0)
  elseif(iK == KEY_TAB) then
    self.Pane, self.Nibble, self.TabFocus = (bH and "asc" or "hex"), 0, true
  elseif(iK == KEY_INSERT) then
    self.Insert = not self.Insert
  elseif(iK == KEY_DELETE) then
    if(not self:DeleteRange() and iP <= #tB) then
      table.remove(tB, iP); self:SetCaret(iP, 0); self:Changed()
    end
  elseif(iK == KEY_BACKSPACE) then
    if(not self:DeleteRange() and iP > 1) then
      table.remove(tB, iP - 1); self:SetCaret(iP - 1, 0); self:Changed()
    end
  else
    return false
  end
  return true
end

-- Byte index, nibble and pane under a panel position
function PANEL:CellAt(nX, nY)
  local cW, nB = self.CharW, self.BPR
  local iR = self.Top + math.floor(nY / self.LineH)
  for iC = 0, nB - 1 do
    local hX, aX, iP = self:HexX(iC), self:AscX(iC), (iR * nB + iC + 1)
    if(nX >= hX and nX < hX + 3 * cW) then return iP, ((nX >= hX + cW) and 1 or 0), "hex" end
    if(nX >= aX and nX < aX + cW) then return iP, 0, "asc" end
  end
end

function PANEL:OpenMenu()
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  if(self:GetRange()) then
    pMenu:AddOption("Cut", function()
      if(self:CopyRange()) then self:DeleteRange() end
    end):SetImage(luapad.ToIcon("cut"))
    pMenu:AddOption("Copy", function() self:CopyRange() end):SetImage(luapad.ToIcon("page_copy"))
    pMenu:AddOption("Delete", function() self:DeleteRange() end):SetImage(luapad.ToIcon("page_delete"))
    pMenu:AddSpacer()
  end
  pMenu:AddOption("Select all", function() self:SelectAll() end):SetImage(luapad.ToIcon("pencil"))
  pMenu:AddOption(self.Insert and "Overwrite mode" or "Insert mode", function()
    self.Insert = not self.Insert
  end):SetImage(luapad.ToIcon("textfield"))
  if(self.OnMenu) then self:OnMenu(pMenu) end -- Owner specific options
  pMenu:Open()
  pMenu:MakePopup()
end

function PANEL:OnMousePressed(iM)
  self.Input:RequestFocus()
  self.Blink = RealTime()
  if(iM == MOUSE_RIGHT) then self:OpenMenu(); return end
  if(iM ~= MOUSE_LEFT) then return end
  local iP, iN, sP = self:CellAt(self:CursorPos())
  if(not iP) then return end
  local bS = isShift()
  if(bS) then self.Anchor = (self.Anchor or self.Caret) end
  self.Pane = sP
  self:SetCaret(iP, iN)
  if(not bS) then self.Anchor = self.Caret end
  self.Drag, self.DragCell, self.DragMoved = true, iP, false
  self:MouseCapture(true)
end

function PANEL:OnMouseReleased(iM)
  if(iM ~= MOUSE_LEFT or not self.Drag) then return end
  self.Drag = false
  self:MouseCapture(false)
  if(self.Anchor == self.Caret) then self.Anchor = nil end
end

--[[
 * Draws one row as runs of bytes with the same class
 * pE > Editor providing the Hack fonts
 * tH > Highlight table of that editor
]]
function PANEL:PaintRow(pE, tH, iB, nY)
  local tB, nB, iC = self.Bytes, self.BPR, 0
  while(iC < nB) do
    local vB = tB[iB + iC + 1]
    if(not vB) then break end
    local sK, iZ = getClass(vB), iC
    local tX, tA = {("%02X"):format(vB)}, {getGlyph(vB)}
    while(iZ + 1 < nB and (iZ + 1) ~= self.GAP) do -- Runs do not cross the gap
      local vN = tB[iB + iZ + 2]
      if(not vN or getClass(vN) ~= sK) then break end
      iZ = iZ + 1
      tX[#tX + 1], tA[#tA + 1] = ("%02X"):format(vN), getGlyph(vN)
    end
    local tC = tH[CLASS[sK]]
    local sF = pE:GetFontName(tobool(tC[2]))
    draw.SimpleText(table.concat(tX, " "), sF, self:HexX(iC), nY, tC[1])
    draw.SimpleText(table.concat(tA), sF, self:AscX(iC), nY, tC[1])
    iC = iZ + 1
  end
end

function PANEL:Paint(nW, nH)
  local pE = self:GetEditor()
  if(not pE) then return true end -- No tab is open, nothing to borrow the look from
  local tH = pE:GetTable().Highlight
  local cW, lH, nB = self.CharW, self.LineH, self.BPR
  -- Gutter and background, same geometry as the editor
  surface.SetDrawColor(self:GetColor("gui.rowlinebar"):Unpack())
  surface.DrawRect(0, 0, cW * GUT + 4, nH)
  surface.SetDrawColor(self:GetColor("gui.background"):Unpack())
  surface.DrawRect(cW * GUT + 5, 0, nW - (cW * GUT + 5), nH)
  local bF, bH = self.Input:HasFocus(), (self.Pane == "hex")
  local nR, sR = self:GetRows(), pE:GetFontName(false)
  local iS, iE = self:GetRange()
  local iCR, iCC = math.floor((self.Caret - 1) / nB), ((self.Caret - 1) % nB)
  for iL = 0, self:GetPageRows() do
    local iRow = self.Top + iL
    if(iRow >= nR) then break end
    local nY, iB = (iL * lH), (iRow * nB)
    if(bF and iRow == iCR) then -- Current line only while focused, like the editor
      surface.SetDrawColor(self:GetColor("gui.currentline"):Unpack())
      surface.DrawRect(cW * GUT + 5, nY, nW - (cW * GUT + 5), lH)
    end
    if(iS) then -- Selection in both panes
      local iA, iZ = math.max(iS, iB + 1), math.min(iE, iB + nB)
      if(iA <= iZ) then
        local cA, cZ = (iA - iB - 1), (iZ - iB - 1)
        surface.SetDrawColor(self:GetColor("gui.selection"):Unpack())
        surface.DrawRect(self:HexX(cA), nY, self:HexX(cZ) + 2 * cW - self:HexX(cA), lH)
        surface.DrawRect(self:AscX(cA), nY, (cZ - cA + 1) * cW, lH)
      end
    end
    draw.SimpleText(("%08X"):format(iB), sR, cW * GUT, nY,
      self:GetColor("gui.rownumbers"), TEXT_ALIGN_RIGHT)
    self:PaintRow(pE, tH, iB, nY)
    if(iRow == iCR) then
      local hX, aX = self:HexX(iCC), self:AscX(iCC)
      local cX = (bH and (hX + self.Nibble * cW) or aX)
      if(not self.Insert) then -- Overwrite: outline what typing replaces
        surface.SetDrawColor(self:GetColor("gui.caretbase"):Unpack())
        surface.DrawOutlinedRect(cX, nY, cW, lH)
      end
      surface.SetDrawColor(self:GetColor("gui.rownumbers"):Unpack()) -- Caret mirror
      surface.DrawOutlinedRect(bH and aX or hX, nY, bH and cW or 2 * cW, lH)
      if(bF and (RealTime() - self.Blink) % 0.8 < 0.4) then -- Blinking caret
        surface.SetDrawColor(self:GetColor("gui.caretbase"):Unpack())
        surface.DrawRect(cX, nY, 1, lH)
      end
    end
  end
  return true
end

vgui.Register("DLuapadHexView", PANEL, "Panel")
