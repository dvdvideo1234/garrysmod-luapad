-- Luapad
-- An in-game scripting environment
-- by DarKSunrise aka Assassini
-- Ported to GMod 13 by SparkZ

luapad = {}

luapad.debugmode = true
luapad.debugsyntax = false
luapad.forcedownload = true
luapad.ignoreconsoleopen = true

local GLOB_CONFIG = {
  FRACGR = 0.61803398875, -- Golden ratio fraction for GUI elements
  PANLSZ = 3 / 4, -- The ratio panel will use according to the screen size
  DAYINS = 86400, -- The amount of second present in one day
  MAXMSL = 60000, -- As the maximum write string limit is 65532
  TIMSFM = {D = "%y/%m/%d", T = "%H:%M:%S"}, -- General timestamp format
  FMQUOT = "\"%s\"", -- Format something to put it in double quotes
  PATENM = "[A-Z_]+", -- General pattern matching a enumeration key
  PATTKN = "^[a-zA-Z_][a-zA-Z0-9_]*$", -- Key must be a single identifier token
  DELIMS = {V = "|", I = "\t", S = "_", N = "[\r\n]+", R = "\r\n?", L = "\n"}, -- Symbols for separators
  TEMSRC = {N = "!", S = "#", F = "@"}, -- Symbols controlling the theme source
  ADDFON = {B = "resource/fonts/%s", V = "[a-z0-9.]+"}, -- Where should the addon load the fonts
  ADDONN = {"Luapad", "luapad"}, -- Generic addon name used for messages and hashes
  DATADR = {"data/", "luapad/"}, -- General data directory used in the entire application
  SAVTAB = {"settings/", "saved_tabs.txt"}, -- Saved tabs configuration from stream info
  SAVTNS = {"Name", "Path", "Term", "Icon", "Teme", "Font", "Tabs", "Tabi", "Wrap", "Gwid", "Shpg"},
  SYNTAX = {"settings/", "%s_syntax_globals.txt"}, -- Syntax global entries file
  THMDEF = {"themes/", "default"}, -- Default theme configuration
  VALDFS = {"[%/\\:%*%?\"<>|]", "^([^%.]+)"}, -- File system name validation
  RESNAM = {CON = true, PRN = true, AUX = true, NUL = true}, -- Disabled folder names
  ICOFMT = "icon16/%s.png", -- Icon path format string
  FMNAME = "untitled%d.txt", -- Untitled new file format string
  MSGCAL = "%s > %s:", -- Used for status messages send across the realms
  FFDRPT = "[%s%s]", -- File format identifier for user messages
  STORKY = "gmod_luapad",    -- Dedicated tab panel key to store stream info
  KEYMTR = setmetatable({}, {__mode = "k"}), -- Weak keys, no cleanup needed
  PRESND = {OK = "ambient/water/drip%s.wav", WR = "ambient/energy/spark%s.wav", ER = "ambient/energy/zap%s.wav"},
  DATFMT = "%Y-%m-%d %H:%M:%S", -- Date and time general format
  CFLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_PRINTABLEONLY, FCVAR_USERINFO),
  RFLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_PRINTABLEONLY, FCVAR_REPLICATED, FCVAR_NOTIFY)
}

-- Generate a file list for handling status bar sounds
for sS, sF in pairs(GLOB_CONFIG.PRESND) do
  local tF = file.Find(string.format("sound/".. sF, "*"), "GAME")
  local sP = string.GetPathFromFilename(sF)
  local sN = string.GetFileFromFilename(sF)
  local sK, iD, sU = sN:format("%d+"), 1, tF[1]
  -- Attach the path because find returns file only
  while(sU) do
    if(string.find(sU, sK)) then
      tF[iD] = sP:format("") .. tF[iD]
      iD = iD + 1
    else
      table.remove(tF, iD)
    end
    sU = tF[iD]
  end
  -- Register the list back
  GLOB_CONFIG.PRESND[sS] = tF
end

-- They can still do cs lua if you don't have 'sv_allowcslua 0'!!!
local VAR_ADM = CreateConVar(GLOB_CONFIG.ADDONN[2].."_adminonly",  1, GLOB_CONFIG.RFLAGS, "Makes the luapad addon admin usable only", 0, 1)
local VAR_EDT = CreateConVar(GLOB_CONFIG.ADDONN[2].."_endataorg",  1, GLOB_CONFIG.RFLAGS, "File operation in the whole data folder", 0, 1)
local VAR_GAM = CreateConVar(GLOB_CONFIG.ADDONN[2].."_engameorg",  1, GLOB_CONFIG.RFLAGS, "File operation in the whole game folder", 0, 1)
local VAR_CHR = CreateConVar(GLOB_CONFIG.ADDONN[2].."_chatmtime",  1, GLOB_CONFIG.RFLAGS, "Chat messages timout for minge settings", 1, 10)
local VAR_ARN = CreateConVar(GLOB_CONFIG.ADDONN[2].."_autorenew", 14, GLOB_CONFIG.RFLAGS, "File grace period for auto renew in days", 0, 1000)
GLOB_CONFIG.VARADM = {VAR_ADM, VAR_EDT, VAR_GAM, VAR_CHR, VAR_ARN}

-- These are the client specific configurations
local VAR_GTW, VAR_TBI, VAR_TBS, VAR_SPR, VAR_WRP, VAR_MXF, VAR_STM, VAR_FSZ, VAR_THM
if(CLIENT) then
  VAR_GTW = CreateConVar(GLOB_CONFIG.ADDONN[2].."_gutterwin",   4, GLOB_CONFIG.CFLAGS, "This stores the inner panel gutter width", 4, 10)
  VAR_TBI = CreateConVar(GLOB_CONFIG.ADDONN[2].."_tabinsert",   0, GLOB_CONFIG.CFLAGS, "Tab key inserts a real tab instead of spaces", 0, 1)
  VAR_TBS = CreateConVar(GLOB_CONFIG.ADDONN[2].."_tabchsize",   2, GLOB_CONFIG.CFLAGS, "How many characters the tab uses when displayed", 1, 8)
  VAR_SPR = CreateConVar(GLOB_CONFIG.ADDONN[2].."_shwprgrph",   0, GLOB_CONFIG.CFLAGS, "Show whitespace and paragraph characters", 0, 1)
  VAR_WRP = CreateConVar(GLOB_CONFIG.ADDONN[2].."_wordwrap",    0, GLOB_CONFIG.CFLAGS, "Wrap long lines to fit the editor width", 0, 1)
  VAR_MXF = CreateConVar(GLOB_CONFIG.ADDONN[2].."_maxunamed",  10, GLOB_CONFIG.CFLAGS, "Maximum number of new files in the folder", 0, 100)
  VAR_STM = CreateConVar(GLOB_CONFIG.ADDONN[2].."_statmsgtm",   1, GLOB_CONFIG.CFLAGS, "Status messages time visible fraction delta", 0, 10)
  VAR_FSZ = CreateConVar(GLOB_CONFIG.ADDONN[2].."_fontisize",   2, GLOB_CONFIG.CFLAGS, "Default font size when argument is not here", 0, 6)
  VAR_THM = CreateConVar(GLOB_CONFIG.ADDONN[2].."_themename","XX", GLOB_CONFIG.CFLAGS, "Syntax highlighting theme being used")
  GLOB_CONFIG.VARUSR = {
    {VAR_GTW, "GetInt"   , function(pT, pA, vV) pA:SetGutterWidth(vV)  ; pA:GetStreamInfo().Gwid = pA:GetGutterWidth()   end},
    {VAR_TBI, "GetBool"  , function(pT, pA, vV) pA:SetTabInsert(vV)    ; pA:GetStreamInfo().Tabi = pA:GetTabInsert()     end},
    {VAR_TBS, "GetInt"   , function(pT, pA, vV) pA:SetTabSize(vV)      ; pA:GetStreamInfo().Tabs = pA:GetTabSize()       end},
    {VAR_SPR, "GetBool"  , function(pT, pA, vV) pA:SetShowParagraph(vV); pA:GetStreamInfo().Shpg = pA:GetShowParagraph() end},
    {VAR_WRP, "GetBool"  , function(pT, pA, vV) pA:SetWordWrap(vV)     ; pA:GetStreamInfo().Wrap = pA:GetWordWrap()      end},
    {VAR_FSZ, "GetInt"   , function(pT, pA, vV) pA:SetFontInfo(vV)     ; pA:GetStreamInfo().Font = pA:GetFontInfo()      end},
    {VAR_THM, "GetString", function(pT, pA, vV) luapad.SetThemeEntry(pT, vV) end}
  }
end

local COLOR_STATUS = {
  ["#TEMCO#"] = Color(  0,   0,   0,   0),
  ["STAT_OK"] = Color(72 , 205,  72, 255),
  ["STAT_WR"] = Color(205, 140,  72, 255),
  ["STAT_ER"] = Color(205,  72,  72, 255),
  ["COMS_OK"] = Color(92 , 205,  92, 255),
  ["COMS_WR"] = Color(205, 140,  92, 255),
  ["COMS_ER"] = Color(205,  92,  92, 255),
  ["COMS_SV"] = Color(156, 241, 255, 200),
  ["COMS_CL"] = Color(255, 241, 122, 200),
  ["COMS_MU"] = Color(100, 220, 100, 200),
  ["COMS_SH"] = Color(170, 140, 210, 255)
}

local ACCEPTED_STREAMS = {
  [GLOB_CONFIG.ADDONN[2]..".Upload"] = true,
  [GLOB_CONFIG.ADDONN[2]..".UploadClient"] = true
}

-- https://heyter.github.io/js-famfamfam-search/
-- Extension configurations
local ENABLE_EXTENS = {
  ["txt"]       = {Icon = "page_white_text"        },
  ["lua"]       = {Icon = "page_white_code"        },
  ["c"]         = {Icon = "page_white_c"           },
  ["h"]         = {Icon = "page_white_h"           },
  ["cpp"]       = {Icon = "page_white_cplusplus"   },
  ["csproj" ]   = {Icon = "page_white_visualstudio"},
  ["vcxproj"]   = {Icon = "page_white_visualstudio"},
  ["vbproj" ]   = {Icon = "page_white_visualstudio"},
  ["fsproj" ]   = {Icon = "page_white_visualstudio"},
  ["pyproj" ]   = {Icon = "page_white_visualstudio"},
  ["dbproj" ]   = {Icon = "page_white_visualstudio"},
  ["wixproj"]   = {Icon = "page_white_visualstudio"},
  ["cs"]        = {Icon = "page_white_csharp"      },
  ["rb"]        = {Icon = "page_white_ruby"        },
  ["ru"]        = {Icon = "page_white_ruby"        },
  ["sh"]        = {Icon = "page_white_tux"         },
  ["md"]        = {Icon = "page_white_put"         },
  ["sql"]       = {Icon = "page_white_database"    },
  ["csv"]       = {Icon = "page_white_excel"       },
  ["tsv"]       = {Icon = "page_white_excel"       },
  ["json"]      = {Icon = "page_white_code_red"    },
  ["yaml"]      = {Icon = "page_white_wrench"      },
  ["xml"]       = {Icon = "page_white_excel"       },
  ["php"]       = {Icon = "page_white_php"         },
  ["html"]      = {Icon = "page_white_world"       },
  ["svg"]       = {Icon = "page_white_vector"      },
  ["coffee"]    = {Icon = "page_white_cup"         },
  ["litcoffee"] = {Icon = "page_white_cup"         }
}

-- Browsed folder configurations
local ENABLE_FOLDER = {
  ["data"     ] = {ID = 1, Icon = "table_save"},
  ["lua"      ] = {ID = 2, Icon = "page_code" },
  ["addons"   ] = {ID = 3, Icon = "package"   },
  ["download" ] = {ID = 4, Icon = "transmit"  },
  ["gamemodes"] = {ID = 5, Icon = "joystick"  }
}

local RESTRICTED_FILES = {
  table.concat(GLOB_CONFIG.DATADR).."welcome.txt",
  table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SAVTAB),
  table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SYNTAX):format("cl"),
  table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SYNTAX):format("sv"),
  "addons/luapad/"..table.concat(GLOB_CONFIG.DATADR).."welcome.txt",
  "addons/luapad/"..table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SAVTAB),
  "addons/luapad/"..table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SYNTAX):format("cl"),
  "addons/luapad/"..table.concat(GLOB_CONFIG.DATADR)..table.concat(GLOB_CONFIG.SYNTAX):format("sv"),
}

local FMSYNTAX_HILIGHT = {
  X = {
    ["package"                   ] = true, ["wire_expression2_funcs"  ] = true,
    ["ArcCW|AttachmentTable"     ] = true, ["ArcCW|BulletProfileDict" ] = true,
    ["ArcCW|ClientMenus"         ] = true, ["CPUGateActions"          ] = true,
    ["CPUGatesSorted"            ] = true, ["E2Lib"                   ] = true,
    ["G_BPClassLoaders"          ] = true, ["G_BPMetaRegistry"        ] = true,
    ["GateActions"               ] = true, ["MediaPlayer"             ] = true,
    ["duplicator|EntityModifiers"] = true, ["duplicator|EntityClasses"] = true,
    ["properties|List"           ] = true, ["derma|SkinList"          ] = true,
    ["SligWolf_Addons"           ] = true, ["StreamRadioLib"          ] = true,
    ["WireGatesSorted"           ] = true, ["bpdermanode"             ] = true,
    ["bplayout"                  ] = true, ["bplist_meta"             ] = true,
    ["bplistdiff_meta"           ] = true, ["bplocalization"          ] = true,
    ["bpmodule_meta"             ] = true, ["bpmodule"                ] = true,
    ["bpnewrender2d_meta"        ] = true, ["bpnewrender2d"           ] = true,
    ["bpmoduleeditor_meta"       ] = true, ["bpmoduleeditor"          ] = true,
    ["bpnode_meta"               ] = true, ["bpnode"                  ] = true,
    ["bpobjectlinker_meta"       ] = true, ["bpobjectlinker"          ] = true,
    ["bppin_meta"                ] = true, ["bppin"                   ] = true,
    ["coastertabmanager|List"    ] = true, ["matproxy|ProxyList"      ] = true,
    ["trackmanager"              ] = true, ["tanktracktool"           ] = true,
    ["jcon|binds"                ] = true, ["net|Receivers"           ] = true,
    ["jcon|configCache"          ] = true, ["jcon|reg"                ] = true,
    ["jcon|jconcali"             ] = true, ["jcon|jconpanel"          ] = true
  },
  N = GLOB_CONFIG.ADDONN[2].. "._sG", -- Name
  I = "[\"%s\"]",   -- Index
  V = " = \"%s\"",  -- Value
  H = " = %s or {}" -- Header
}

local PATPATH_CONVERT = {
  {GLOB_CONFIG.DELIMS.V.."+", ""},
  {GLOB_CONFIG.DELIMS.I.."+", ""},
  {"[\\/]+", "/"}, {"%.%./" , ""},
  {"^%.+"  , "" }, {"%.+$"  , ""},
  {"^[/]+" , "" }, {"[/]+$" , ""}, Divr = "/",
  Save = {GLOB_CONFIG.DELIMS.I.."+", ""},
  Sors = {"^"..GLOB_CONFIG.DATADR[1], "", 1},
  Base = {"^"..GLOB_CONFIG.DATADR[2], "", 1},
}

local FMSYNTAX_METATYP = {
  ["string"            ] = {ID = TYPE_STRING          },
  ["table"             ] = {ID = TYPE_TABLE           },
  ["thread"            ] = {ID = TYPE_THREAD          },
  ["Entity"            ] = {ID = TYPE_ENTITY          },
  ["Player"            ] = {ID = TYPE_ENTITY          },
  ["Weapon"            ] = {ID = TYPE_ENTITY          },
  ["NPC"               ] = {ID = TYPE_ENTITY          },
  ["Vehicle"           ] = {ID = TYPE_ENTITY          },
  ["CSEnt"             ] = {ID = TYPE_ENTITY          },
  ["NextBot"           ] = {ID = TYPE_ENTITY          },
  ["Vector"            ] = {ID = TYPE_VECTOR          },
  ["Angle"             ] = {ID = TYPE_ANGLE           },
  ["PhysObj"           ] = {ID = TYPE_PHYSOBJ         },
  ["ISave"             ] = {ID = TYPE_SAVE            },
  ["IRestore"          ] = {ID = TYPE_RESTORE         },
  ["CTakeDamageInfo"   ] = {ID = TYPE_DAMAGEINFO      },
  ["CEffectData"       ] = {ID = TYPE_EFFECTDATA      },
  ["CMoveData"         ] = {ID = TYPE_MOVEDATA        },
  ["CRecipientFilter"  ] = {ID = TYPE_RECIPIENTFILTER },
  ["CUserCmd"          ] = {ID = TYPE_USERCMD         },
  ["IMaterial"         ] = {ID = TYPE_MATERIAL        },
  ["Panel"             ] = {ID = TYPE_PANEL           },
  ["CLuaParticle"      ] = {ID = TYPE_PARTICLE        },
  ["CLuaEmitter"       ] = {ID = TYPE_PARTICLEEMITTER },
  ["ITexture"          ] = {ID = TYPE_TEXTURE         },
  ["ConVar"            ] = {ID = TYPE_CONVAR          },
  ["IMesh"             ] = {ID = TYPE_IMESH           },
  ["VMatrix"           ] = {ID = TYPE_MATRIX          },
  ["CSoundPatch"       ] = {ID = TYPE_SOUND           },
  ["pixelvis_handle_t" ] = {ID = TYPE_PIXELVISHANDLE  },
  ["DynamicLight"      ] = {ID = TYPE_DLIGHT          },
  ["IVideoWriter"      ] = {ID = TYPE_VIDEO           },
  ["File"              ] = {ID = TYPE_FILE            },
  ["CLuaLocomotion"    ] = {ID = TYPE_LOCOMOTION      },
  ["PathFollower"      ] = {ID = TYPE_PATH            },
  ["CNavArea"          ] = {ID = TYPE_NAVAREA         },
  ["IGModAudioChannel" ] = {ID = TYPE_SOUNDHANDLE     },
  ["CNavLadder"        ] = {ID = TYPE_NAVLADDER       },
  ["CNewParticleEffect"] = {ID = TYPE_PARTICLESYSTEM  },
  ["ProjectedTexture"  ] = {ID = TYPE_PROJECTEDTEXTURE},
  ["PhysCollide"       ] = {ID = TYPE_PHYSCOLLIDE     },
  ["SurfaceInfo"       ] = {ID = TYPE_SURFACEINFO     },
  ["Color"             ] = {ID = TYPE_COLOR           }
}

--[[
 * Checks whenever the parameter is present
]]
function luapad.IsHere(vA)
  return (vA ~= nil and vA ~= "")
end

--[[
 * Checks whenever the parameter is present
]]
function luapad.ToColor(vA, nD)
  return math.floor(math.Clamp(tonumber(vA) or nD, 0, 255))
end

-- https://heyter.github.io/js-famfamfam-search/
function luapad.ToIcon(sIco)
  return GLOB_CONFIG.ICOFMT:format(tostring(sIco))
end

--[[
 * Protects from spam messages
]]
local function canReplyTo(pUser)
  local nT, tR = CurTime(), GLOB_CONFIG.KEYMTR
  if((tR[pUser] or 0) > nT) then return false end
  tR[pUser] = nT + VAR_CHR:GetFloat()
  return true -- One reply per player every 2 seconds
end

--[[
 * Checks whenever the user is admin
 * oU > Played being checked
 * bS > Force checking for super-admin
]]
local function luapadIsAdmin(oU, bS)
  if(not IsValid(oU)) then return false end
  if(not oU:IsPlayer()) then return false end
  if(bS) then return oU:IsSuperAdmin() end
  return oU:IsAdmin()
end

--[[
 * Decodes a theme source string
 * sT > Theme string to decode
 * Returns:
 * [1] > The theme is inverted
 * [2] > Either file or skin char
 * [3] > Actual theme name
]]
function luapad.DecodeTheme(sT)
  local bI, sI, sD = false, "", ""
  if(not isstring(sT)) then return bI, sI, sD end
  local tT = GLOB_CONFIG.TEMSRC
  local sI, bI = sT:sub(1, 1), false
  if(sI == tT.N) then
    local nS, nE = sT:find(sI.."+")
    bI = ((nE - nS + 1) % 2) > 0
    sI = sT:sub(nE + 1, nE + 1)
    sI = (sI == tT.S or sI == tT.F) and sI or ""
    sD = (sI == "") and sT:sub(nE + 1) or sT:sub(nE + 2)
  else
    sI = sT:sub(1, 1)
    sI = (sI == tT.S or sI == tT.F) and sI or ""
    sD = (sI == "") and sT or sT:sub(2, -1)
  end
  return bI, sI, sD
end

--[[
 * The reverse process of the function above
]]
function luapad.EncodeTheme(bI, sI, sD)
  local tT, bI = GLOB_CONFIG.TEMSRC, tobool(bI)
  local sI, sD = tostring(sI or ""), tostring(sD or "")
  return (bI and (tT.N..sI..sD) or (sI..sD))
end

--[[
 * Checks if the path has disabled folder names
]]
function luapad.IsPath(sP)
  local sP = tostring(sP or "")
  if(not luapad.IsHere(sP)) then return false end
  local tP = PATPATH_CONVERT
  local tD = GLOB_CONFIG.RESNAM
  for iP = 1, #tP do
    sP = string.gsub(sP, unpack(tP[iP]))
  end
  local tN = tP.Divr:Explode(sP, false)
  for iN = 1, #tN do
    local sN = tN[iN]:upper()
    if(tD[sN]) then return false end
  end
  return true, sP
end

--[[
 * Calculates an inverted color
 * vC > Color to be inverted
 * bP > Revert in place flag
]]
function luapad.GetInvertColor(vC, bP)
  if(not IsColor(vC)) then return nil end
  local nR, nG, nB, nA = vC:Unpack()
  nR = luapad.ToColor(255 - nR, 0)
  nG = luapad.ToColor(255 - nG, 0)
  nB = luapad.ToColor(255 - nB, 0)
  if(bP) then
    vC:SetUnpacked(nR, nG, nB, nA)
    return vC
  else
    return Color(nR, nG, nB, nA)
  end
end

-- Client only. Draws an already formatted colored line in the chat
local function luapadSetChatDraw(sKey, sMsg)
  local cBas = COLOR_STATUS["COMS_CL"]
  local cDrw = COLOR_STATUS[sKey] or color_white
  chat.AddText(cBas, "["..GLOB_CONFIG.ADDONN[1].."] ", cDrw, sMsg)
end

--[[
 * The path provided is always relative to the game folder
]]
local function canOperateIn(sPath)
  local tP = PATPATH_CONVERT
  local bB, sB, oB = luapad.GetPath(sPath)
  local sN = oB:gsub("/.*$", "")
  local tC = ENABLE_FOLDER[sN]
  if(not tC) then return false end
  if(VAR_GAM:GetBool()) then return true end
  if(bB) then -- In the data folder
    if(VAR_EDT:GetBool()) then return true end
    local nS, nE = sB:find(tP.Base[1])
    if(nS and nE and nS == 1) then return true end
    return false -- Data specific access
  end; return false
end

--[[
 * Checks if the user can use the addon
 * pUser  > The player to be checked
 * bSudo > Require admin rights even when the admin-only convar is off
 * bImsg > Let the caller handle the message. Ignore sending to the chat
]]
local function canUserAccess(pUser, bSudo, bImsg)
  if(not IsValid(pUser)) then return false end
  if(game.SinglePlayer()) then return true end
  if(bSudo or VAR_ADM:GetBool()) then
    local bA = luapadIsAdmin(pUser, true)
    -- Only the server needs the gate. The client message is local
    if(not (bA or bImsg) and (CLIENT or canReplyTo(pUser))) then
      luapad.SetChat(pUser, "luapad.access.admin_only", "COMS_ER", pUser:Nick())
    end
    return bA
  end
  return true
end

local function canUserAcceptStream(ply, index)
  if(not ACCEPTED_STREAMS[index]) then return false end
  if(not luapadIsAdmin(ply, true)) then return false end
  return true -- Accepted steam form an admin
end

local function canWriteString(sCon)
  return (string.len(tostring(sCon or "")) <= GLOB_CONFIG.MAXMSL)
end

--[[
 * Visibility if the status bar does not include the frame visibility
 * Invalid or missing panels are count as invisible so return false
 * pPan > Panel to be checked for visibility (usually status bar)
]]
local function luapadIsVisible(pPan)
  if(SERVER) then return false end
  local pB = (IsValid(pPan) and pPan or nil)
  if(not pB) then return false end
  while(IsValid(pB)) do
    if(not pB:IsVisible()) then return false end
    pB = pB:GetParent()
  end; return true
end

--[[
 Returns true if
  1. Automatic renew is enabled
  2. File is missing from the system
  3. File has an invalid timestamp
  4. File is older than the interval
 Returns false otherwise
 * sN > File full path in the mounted FS
 * sP > The internal mount FS name
]]
local function isAutoRenewDue(sN, sP)
  local nD = VAR_ARN:GetFloat()
  if(nD == 0) then return false end
  local bE = file.Exists(sN, sP)
  if(not bE) then return true end
  local nT = file.Time(sN, sP)
  if(nT == 0) then return true end
  local nC = nD * GLOB_CONFIG.DAYINS
  return (os.time() - nT) > nC
end

local function getString(...)
  local tA, nA = table.Pack(...)
  for iA = 1, nA do tA[iA] = tostring(tA[iA]) end
  return unpack(tA)
end

--[[
 * Writes the format arguments as strings (count first)
]]
local function luapadWriteArgs(...)
  local nA = select("#", ...)
  net.WriteUInt(nA, 8)
  for iA = 1, nA do
    net.WriteString(tostring(select(iA, ...)))
  end
end

--[[
 * Reads the format arguments back in the same order
]]
local function luapadReadArgs()
  local nA, tA = net.ReadUInt(8), {}
  for iA = 1, nA do tA[iA] = net.ReadString() end
  return unpack(tA, 1, nA)
end

local function runScriptHandler(sCon, sID, aSta, bSkp)
  if(SERVER) then return end
  if(not (bSkp or canUserAccess(LocalPlayer()))) then return end

  local oR = CompileString(sCon, sID, false)
  if(isfunction(oR)) then -- Compiled successfully
    local bS, sE = pcall(oR)
    if bS then -- The code executes successfully
      aSta(language.GetPhrase("luapad.execute.ok"), "COMS_CL", sID)
    else -- The code gives an error at runtime
      aSta(language.GetPhrase("luapad.execute.runtime"), "COMS_ER", sE)
    end
  else -- Error during compilation
    aSta(language.GetPhrase("luapad.execute.compile"), "COMS_ER", oR)
  end
end

--[[
 * Global shared function to show status in the console
]]
function luapad.SetConsole(sFmt, sKey, ...)
  if(not sKey) then return end
  local cDrw = COLOR_STATUS[sKey]
  if(not cDrw) then return end
  local sFmt = tostring(sFmt or "")
  local cTmc = COLOR_STATUS["#TEMCO#"]
  local sDes = GLOB_CONFIG.ADDONN[1]..": "
  local bFor = (select("#", ...) > 0)
  local sMsg = bFor and sFmt:format(getString(...)) or sFmt
  cTmc.r, cTmc.g = cDrw.r, cDrw.g
  cTmc.b, cTmc.a = cDrw.b, cDrw.a

  MsgC(cTmc, sDes..sMsg.."\n")
end

--[[
 * Populates the status bar with the popper message
 * The message alpha is fading until it disappears
 * sFmt > Message format. All substitutions are strings
 * sKey > Color key from the status table
 * ...  > The values that match the format string
]]
function luapad.SetStatus(sFmt, sKey, ...)
  if(CLIENT) then
    if(not sKey) then return end
    local cDrw = COLOR_STATUS[sKey]
    if(not cDrw) then return end -- Phrase key or plain text
    local pB = luapad.Statusbar
    local cTmc = COLOR_STATUS["#TEMCO#"]
    local bFor = (select("#", ...) > 0)
    local sFmt = language.GetPhrase(tostring(sFmt or ""))
    local sMsg = bFor and sFmt:format(getString(...)) or sFmt
    -- Proceed with drawing in case the panel is visible
    if(luapadIsVisible(pB)) then
      local tD = GLOB_CONFIG.DELIMS
      local tP = GLOB_CONFIG.PRESND
      local tE = tD.S:Explode(sKey)
      local tS = (tP[tE[2]] or tP["OK"])
      local nT, nS, nC = VAR_STM:GetFloat(), #tS, 0.01
      local sI = GLOB_CONFIG.ADDONN[2]..".Statusbar.Fade"
      local nF = math.max(((nT > 0) and ((255 * nC) / nT) or 0), 0)
      if(nF == 0) then return end -- Status message disabled
      -- Use the temporary color. Internal is just reference assign
      cTmc.r, cTmc.g = cDrw.r, cDrw.g
      cTmc.b, cTmc.a = cDrw.b, cDrw.a
      -- Remove the timer in case it is present
      timer.Remove(sI); pB:Clear()
      -- Create a label item to hold the message
      local pLab = vgui.Create("DLabel", pB)
      pLab:SetText(sMsg)
      pLab:SetTextColor(cTmc) -- Reference assignment
      pLab:SizeToContents()
      -- Fire the timer up so the color can fade
      timer.Create(sI, nC, 0,
        function() -- Remove timer when label is invalid
          if(not IsValid(pLab)) then timer.Remove(sI); return end
          local cBar = pLab:GetTextColor()
          cBar.a = math.Clamp(cBar.a - nF, 0, 255)
          pLab:SetTextColor(cBar)
          if (cBar.a == 0) then timer.Remove(sI)
            if(IsValid(pLab)) then pLab:Remove() end
          end
        end)
      -- Add out new label
      pB:Add(pLab)
      -- https://wiki.facepunch.com/gmod/HL2_Sound_List
      if(nS > 0) then -- Play a custom random sound
        surface.PlaySound(tS[math.random(1, nS)])
      end
    else -- Application panel is not present use console
      luapad.SetConsole(sFmt, sKey, ...)
    end
  else -- Server sends the key and the arguments. The client translates
    local oUsr = select(1, ...)
    if(not IsValid(oUsr)) then return end
    if(not oUsr:IsPlayer()) then return end
    local sP = GLOB_CONFIG.ADDONN[2]
    net.Start(sP..".StatusCallback")
    net.WriteString(tostring(sFmt or ""))
    net.WriteString(sKey) -- Everything after the player
    luapadWriteArgs(select(2, ...))
    net.Send(oUsr)
  end
end

--[[
 * Global shared function to show a colored message in the chat
 * Works from both realms. Same arguments as other outputs
 * pUser > The player to receive the message (ignored on the client)
 * sFmt  > Message format. All substitutions are strings
 * sKey  > Color key from the status table
 * ...   > The values that match the format string
]]
function luapad.SetChat(pUser, sFmt, sKey, ...)
  if(not sKey) then return end
  local cDrw = COLOR_STATUS[sKey]
  if(not cDrw) then return end
  local sFmt = tostring(sFmt or "")
  if(SERVER) then -- Send the key and the arguments. The client translates
    if(not IsValid(pUser)) then return end
    net.Start(GLOB_CONFIG.ADDONN[2]..".ChatText")
    net.WriteString(sFmt)
    net.WriteString(sKey)
    luapadWriteArgs(...)
    net.Send(pUser)
  else -- The prefix is added by the chat draw routine
    local sFmt = language.GetPhrase(sFmt)
    local bFor = (select("#", ...) > 0)
    luapadSetChatDraw(sKey, bFor and sFmt:format(getString(...)) or sFmt)
  end
end

--[[
 Generates a Lua based syntax highlighting file
]]
local function luapadSetSyntaxGlobals()
  -- Generate a syntax highlighting configuration file based on the instance
  local tB, tS = GLOB_CONFIG.DATADR, GLOB_CONFIG.SYNTAX
  if(not file.IsDir(tB[2]..tS[1], "DATA")) then file.CreateDir(tB[2]..tS[1]) end
  local sG = tB[2]..table.concat(tS):format(SERVER and "sv" or "cl")

  -- Check whenever the file has to be renewed and generate it again
  local bE, bA = file.Exists(sG, "DATA"), isAutoRenewDue(sG, "DATA")
  if(bE and not bA) then return end -- Exists and not auto renewed

  -- Replace the file on the instance
  local fS = file.Open(sG, "wb", "DATA")
  if(not fS) then -- The file open attempt has failed
    luapad.SetConsole("Failed opening globals: %s", "STAT_WR", sG)
    return -- Exit the routine end report the status
  end

  -- Allocate placeholders for registry elements
  local tMeta, tEnum, tPass = {}, {}, {}
  local tX = FMSYNTAX_HILIGHT.X -- Terminate recurs early
  local sN, sV = FMSYNTAX_HILIGHT.N, FMSYNTAX_HILIGHT.V
  local sI, sH = FMSYNTAX_HILIGHT.I, FMSYNTAX_HILIGHT.H

  local function extractStringKeys(tS, sB)
    if(not istable(tS)) then return {} end
    local tK = table.GetKeys(tS)
    local sP, nD = GLOB_CONFIG.PATTKN, 0
    for aK, aV in pairs(tK) do
      if(not (isstring(aV) and aV:find(sP))) then
        tK[aK] = nil; nD = nD + 1 -- The highlighter can never match this key
      end
    end
    if(luapad.debugmode and sB and nD > 0) then
      luapad.SetConsole("Syntax %s skipped %s non-token keys!", "STAT_WR", sB, nD)
    end
    return table.ClearKeys(tK, false)
  end

   -- Global registry includes itself
  local function exportSyntax(sB, tS, iD, sK)
    local iD, nU = math.max((tonumber(iD) or 0), 0), 0
    if(iD > 5) then return end -- Recursion depth
    if(tPass[tS]) then return end -- Already registered
    tPass[tS] = true -- Mark this table as processed
    local sD = GLOB_CONFIG.DELIMS.V
    local sP, sK = GLOB_CONFIG.PATENM, tostring(sK or "")
    local sU, rU = sB:gsub("^.-%[\"", ""):gsub("\"%]$", "")
    local tK, sC = extractStringKeys(tS, sB), ("\"][\"")
    local tU, bH, bS = sC:Explode(sU), true, false; nU = (#tU + 1)
    table.sort(tK, function(u, v) return u < v end)
    for iE = 1, #tK do -- Loop alphabetically
      local vK = tK[iE]
      local vE = tS[vK]
      local vO = (iD == 0) and vK or (sK..sD..vK)
      if(isfunction(vE)) then
        if(bH) then bH = false
          fS:Write(sB)
          fS:Write(sH:format(sB))
          fS:Write("\n")
        end
        bS = true
        fS:Write(sB)
        fS:Write(sI:format(vK))
        fS:Write(sV:format("f"))
        fS:Write("\n")
      elseif(string.upper(vK) == vK and vK:match(sP)) then
        if(bH) then bH = false
          fS:Write(sB)
          fS:Write(sH:format(sB))
          fS:Write("\n")
        end
        if(rU == 0) then table.insert(tEnum, vK) else
          tU[nU] = vK; bS = true -- Register local enums
          table.insert(tEnum, table.concat(tU, sC))
        end -- Nothing is replaced no keys registered
      elseif(istable(vE)) then
        if(not table.IsEmpty(vE) and not tX[vO]) then
          if(bH) then bH = false
            fS:Write(sB)
            fS:Write(sH:format(sB))
            fS:Write("\n")
          end
          local bF = exportSyntax(sB..sI:format(vK), vE, iD + 1, vO)
        end
      end
    end
    return bS
  end

  fS:Write("-- This is an automatically generated cache file on the server-side\n")
  fS:Write("-- The content includes global functions, meta-tables, and enumerations\n")
  fS:Write("-- Don't touch it, or you'll probably mess up your syntax highlighting\n")
  fS:Write("-- The timestamp of this generated file is ["..os.date(GLOB_CONFIG.DATFMT).."]\n")

  fS:Write("\n-- Global functions and libraries\n\n")
  local tK = extractStringKeys(_G) -- Global registry includes itself
  table.sort(tK, function(u, v) return u < v end); exportSyntax(sN, _G)

  local nE = #tEnum
  if(nE > 0) then
    fS:Write("\n-- Enumerations\n\n")
    table.sort(tEnum, function(u, v) return u < v end)
    for iE = 1, nE do -- Loop alphabetically
      local sK = tEnum[iE]
      fS:Write(sN)
      fS:Write(sI:format(sK))
      fS:Write(sV:format("e"))
      fS:Write("\n")
    end
  end

  fS:Write("\n-- Meta-tables\n\n")
  -- https://wiki.facepunch.com/gmod/Enums/TYPE
  local sS = "-- Source: [%s][%s]\n"
  local tK = table.GetKeys(FMSYNTAX_METATYP)
  table.sort(tK, function(u, v) return u < v end)
  for iM = 1, #tK do -- Loop alphabetically
    local sC = tK[iM]
    local vM = FMSYNTAX_METATYP[sC]
    if (vM.ID) then -- Type exists in TypeID
      local mM = FindMetaTable(sC)
      if(mM and istable(mM)) then
        local tK, bH = extractStringKeys(mM, sC), true
        for iK = 1, #tK do
          local n = tK[iK]
          local e = mM[n]
          if (isfunction(e) and not tMeta[n]) then
            if(bH) then bH = false
              fS:Write(sS:format(tostring(vM.ID), sC))
            end
            fS:Write(sN)
            fS:Write(sI:format(n))
            fS:Write(sV:format("m"))
            fS:Write("\n"); tMeta[n] = true
          end
        end; if(not bH) then fS:Write("\n") end
      end
    end
  end

  local sQ, sD = GLOB_CONFIG.FMQUOT, GLOB_CONFIG.DATADR[1]
  local sP = sQ:format(GLOB_CONFIG.FFDRPT:format(sD..sG, ""))
  local sC = sQ:format("COMS_"..(SERVER and "SV" or "CL"))
  local sF = sQ:format("Syntax imported: %s")
  local sT = "luapad.SetConsole(%s, %s, %s)\n"
  fS:Write("-- Write a console message for the imported syntax\n") 
  fS:Write(sT:format(sF, sC, sP))
  
  fS:Flush(); fS:Close()
  luapad.SetConsole("Syntax globals generated: %s", "STAT_OK", sG)
end

--[[
 * Runs a syntax file from the DATA folder in a sandbox
 * Never "GAME", so download/ is never involved
 * The file can only fill luapad._sG and log to the console
 * sR > "cl" or "sv", which realm's tokens the file holds
 * Return: Boolean success status
]]
local function luapadLoadSyntax(sR)
  local sF = GLOB_CONFIG.DATADR[2]..table.concat(GLOB_CONFIG.SYNTAX):format(sR)
  local sC = file.Read(sF, "DATA"); if(not sC) then return false end
  local fC = CompileString(sC, sF, false); if(not isfunction(fC)) then
    luapad.SetConsole("Syntax compile error: %s", "STAT_ER", fC); return false end
  luapad._sG = luapad._sG or {} -- Get a reference to the current highlight
  setfenv(fC, {luapad = {_sG = luapad._sG, SetConsole = luapad.SetConsole}})
  local bS, sE = pcall(fC); if(not bS) then -- Run the custom highlight code
    luapad.SetConsole("Syntax runtime error: %s", "STAT_ER", sE); return false
  end; return true
end

-- Load the client tokens. When present the server tokens also
local function luapadSyntaxInit() -- Create an action routine generator
  luapadSetSyntaxGlobals() -- Client tokens, generated after everything has loaded
  if(luapadLoadSyntax("cl")) then luapadLoadSyntax("sv") else -- Fallback
    include(GLOB_CONFIG.DATADR[2].."syntax_globals.lua") -- Shipped tokens fallback
  end
end

-- Load the highlighting tokens using various events after the game has been started
if(GAMEMODE) then
  luapadSyntaxInit() -- Lua refresh: The game is already running
else
  hook.Remove("InitPostEntity", GLOB_CONFIG.ADDONN[2]..".SyntaxLoad")
  hook.Add("InitPostEntity", GLOB_CONFIG.ADDONN[2]..".SyntaxLoad", luapadSyntaxInit)
end
concommand.Add(GLOB_CONFIG.ADDONN[2].."_syntax_reload", luapadSyntaxInit) -- Console command

if (SERVER) then
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".Upload")
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".ChatText")
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".UploadClient")
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".AdminSetting")
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".BroadcastUsers")
  util.AddNetworkString(GLOB_CONFIG.ADDONN[2]..".StatusCallback")

  if (luapad.forcedownload) then
    AddCSLuaFile("autorun/luapad.lua")
    AddCSLuaFile("vgui/luapad_editor.lua")
    AddCSLuaFile("vgui/luapad_hexview.lua")
    AddCSLuaFile("luapad/syntax_globals.lua")
  end

  -- https://www.1001fonts.com/monospaced+programming-fonts.html
  local tFon = file.Find(GLOB_CONFIG.ADDFON.B:format("luapad_*.ttf"), "GAME")
  if(tFon and istable(tFon) and tFon[1]) then
    for iF = 1, #tFon do local sF = tFon[iF]
      if(sF:match(GLOB_CONFIG.ADDFON.V)) then
        resource.AddSingleFile(GLOB_CONFIG.ADDFON.B:format(tFon[iF]))
      end
    end
  end

  -- The server owners can write their own custom welcome files
  if(file.Exists(GLOB_CONFIG.DATADR[2].."welcome.txt", "DATA")) then
    resource.AddSingleFile(table.concat(GLOB_CONFIG.DATADR).."welcome.txt")
  end

  -- The server owners can write their own custom about files
  if(file.Exists(GLOB_CONFIG.DATADR[2].."about.txt", "DATA")) then
    resource.AddSingleFile(table.concat(GLOB_CONFIG.DATADR).."about.txt")
  end

  net.Receive(GLOB_CONFIG.ADDONN[2]..".AdminSetting",
    function(len, ply) -- Always admin, regardless of `luapad_adminonly`
      if(not canUserAccess(ply, true)) then return end
      local tC, sP = GLOB_CONFIG.VARADM, GLOB_CONFIG.ADDONN[2]
      local nN, nU, nC = net.ReadUInt(8), 0, #tC

      if(nN > nC) then
        luapad.SetStatus("luapad.settings.admin.overflow", "COMS_ER", ply, nN, nC)
        return
      end

      for iD = 1, nN do
        local sN, sV = net.ReadString(), net.ReadString()
        local vC = nil -- Search for the convar in the whitelist
        for iC = 1, nC do
          if(tC[iC]:GetName() == sN) then vC = tC[iC]; break end
        end
        if(vC) then
          local nL, nH, bU = vC:GetMin(), vC:GetMax(), false
          local vV = sV -- String convars take the value as is
          if(nL or nH) then vV = tonumber(sV) -- Numeric convars are clamped
            if(vV) then
              vV = math.Clamp(vV, nL or vV, nH or vV)
              bU = (tonumber(vC:GetString()) ~= vV)
            end
          else
            bU = (vV ~= vC:GetString())
          end
          if(bU) then nU = nU + 1
            RunConsoleCommand(sN, tostring(vV))
            luapad.SetConsole("Admin %s changed [%s] to [%s]", "COMS_SV", ply:Nick(), sN, vV)
          end
        end
      end

      if(nU > 0) then -- Report back to the panel status bar
        luapad.SetStatus("luapad.settings.admin.updated", "COMS_OK", ply, nU, nN)
      else
        luapad.SetStatus("luapad.settings.admin.current", "COMS_WR", ply)
      end
    end)

  net.Receive(GLOB_CONFIG.ADDONN[2]..".Upload",
    function(len, ply)
      -- Superadmins only. A denied player gets the throttled chat message
      -- and its payload is never read from the net message
      if(not canUserAccess(ply, true)) then return end

      local sS, sI = net.ReadString(), net.ReadString()
      local bC = net.ReadBool()
      local sK, sE, cM, vA -- Phrase key, console text, color, argument

      local oR = CompileString(sS, sI, false)
      if(isfunction(oR)) then -- Compiled successfully
        local bS, sR = pcall(oR)
        if bS then -- The code executes successfully
          sK, sE, cM, vA = "luapad.execute.ok", "Execute %s successfully!", "COMS_SV", sI
        else -- The code gives an error at runtime
          sK, sE, cM, vA = "luapad.execute.runtime", "Runtime error: %s", "COMS_ER", sR
        end
      else -- Error during compilation
        sK, sE, cM, vA = "luapad.execute.compile", "Compilation error: %s", "COMS_ER", oR
      end

      if(bC) then -- The server console has no language library
        luapad.SetConsole(sE, cM, vA)
      else -- The client translates the key
        luapad.SetStatus(sK, cM, ply, vA)
      end
    end)

  net.Receive(GLOB_CONFIG.ADDONN[2]..".UploadClient",
    function(len, ply)
      -- Super admins only. Same gated denial as above
      if(not canUserAccess(ply, true)) then return end

      local sP = GLOB_CONFIG.ADDONN[2]
      local sS, sI = net.ReadString(), net.ReadString()

      net.Start(sP..".BroadcastUsers")
      net.WriteString(sS)
      net.WriteString(sI)
      net.Broadcast()

      -- Sent the status back to the client with the opened panel
      luapad.SetStatus("luapad.execute.broadcast", "COMS_OK", ply, sI)
    end)

  return
end

if (CLIENT) then

  net.Receive(GLOB_CONFIG.ADDONN[2]..".ChatText",
    function()
      local sF, sK = net.ReadString(), net.ReadString()
      luapad.SetChat(nil, sF, sK, luapadReadArgs())
    end)

  net.Receive(GLOB_CONFIG.ADDONN[2]..".BroadcastUsers",
    function(len)
      runScriptHandler(net.ReadString(), net.ReadString(), luapad.SetConsole, true)
    end)

  net.Receive(GLOB_CONFIG.ADDONN[2]..".StatusCallback",
    function() -- Output in the client panel
      local sF, sK = net.ReadString(), net.ReadString()
      luapad.SetStatus(sF, sK, luapadReadArgs())
    end)
end

function luapad.About()
  if(SERVER) then return end

  local sD = GLOB_CONFIG.DATADR[2]
  if (not file.Exists(sD.."about.txt", "DATA")) then
    return
  end

  luapad.AddTab("about.txt", file.Read(sD.."about.txt", "DATA"), table.concat(GLOB_CONFIG.DATADR), nil, "comment")
end


--[[
 * Shows a standard confirmation dialog window
 * sMsg  > The message being send to the user
 * sTxt  > Enable text entry and fill it with this value
 * fnSuc > Function to run then the left button is clicked
 * fnDsc > Function to run then the right button is clicked
 * sSuc  > Label to use for the left button
 * sDsc  > Label to use for the right button
]]
function luapad.ShowConfirmDialog(sMsg, sTxt, fnSuc, fnDsc, sSuc, sDsc)
  if(SERVER) then return end

  local pFrame = vgui.Create("DFrame")
  if(not IsValid(pFrame)) then return end

  pFrame:SetTitle(GLOB_CONFIG.ADDONN[1])
  pFrame:SetDraggable(false)
  pFrame:ShowCloseButton(false)
  pFrame:SetBackgroundBlur(true)
  pFrame:SetDrawOnTop(true)

  local pSors = vgui.Create("DPanel", pFrame)
  if(not IsValid(pSors)) then return end

  pSors:SetPaintBackground(false)

  local pText
  local pMesg = vgui.Create("DLabel", pSors)
  if(not IsValid(pMesg)) then return end

  pMesg:SetText(sMsg or "<Message text here>")
  pMesg:SizeToContents()
  pMesg:SetContentAlignment(5)
  pMesg:SetTextColor(color_white)

  if(luapad.IsHere(sTxt)) then
    pText = vgui.Create("DTextEntry", pSors)
    if(not IsValid(pText)) then return end

    pText:SetText(tostring(sTxt or ""))
    pText.OnEnter = function()
      pFrame:Close()
      local bS, sE = pcall(fnSuc, pText:GetValue()); if(not bS) then
        luapad.SetStatus("luapad.dialog.enter_err", "STAT_ER", pText:GetValue(), sE) end
    end
  end

  local pBase = vgui.Create("DPanel", pFrame)
  if(not IsValid(pBase)) then return end

  pBase:SetTall(30)
  pBase:SetPaintBackground(false)

  local pA = vgui.Create("DButton", pBase)
  if(not IsValid(pA)) then return end
  pA:SetText( sSuc or "#dialog.ok" )
  pA:SizeToContents()
  pA:SetTall(20)
  pA:SetWide(pA:GetWide() + 20)
  pA:SetPos(5, 5)
  pA.DoClick = function()
    pFrame:Close()
    if(pText) then
      local bS, sE = pcall(fnSuc, pText:GetValue()); if(not bS) then
        luapad.SetStatus("luapad.dialog.accept_val_err", "STAT_ER", pText:GetValue(), sE) end
    else
      local bS, sE = pcall(fnSuc); if(not bS) then
        luapad.SetStatus("luapad.dialog.accept_err", "STAT_ER", sE) end
    end
  end

  local pC = vgui.Create("DButton", pBase)
  if(not IsValid(pC)) then return end

  pC:SetText(sDsc or "#dialog.cancel")
  pC:SizeToContents()
  pC:SetTall(20)
  pC:SetWide(pC:GetWide() + 20)
  pC:SetPos(5, 5)
  pC.DoClick = function()
    pFrame:Close()
    if (fnDsc) then
      if(pText) then
        local bS, sE = pcall(fnDsc, pText:GetValue()); if(not bS) then
          luapad.SetStatus("luapad.dialog.cancel_val_err", "STAT_ER", pText:GetValue(), sE) end
      else
        local bS, sE = pcall(fnDsc); if(not bS) then
          luapad.SetStatus("luapad.dialog.cancel_err", "STAT_ER", sE) end
      end
    end
  end
  pC:MoveRightOf(pA, 5)

  pBase:SetWide(pA:GetWide() + 5 + pC:GetWide() + 10)

  local nW, nH = pMesg:GetSize()
  nW = math.max( nW, 400 )

  pFrame:SetSize(nW + 50, nH + 25 + 75 + 10)
  pFrame:Center()

  pSors:StretchToParent(5, 25, 5, 45)
  pMesg:StretchToParent(5, 5, 5, 35)

  if(pText) then
    pText:StretchToParent(5, nil, 5, nil)
    pText:AlignBottom(5)
    pText:RequestFocus()
    pText:SelectAllText(true)
  end

  pBase:CenterHorizontal()
  pBase:AlignBottom(8)

  pFrame:MakePopup()
  pFrame:DoModal()

  return pFrame
end

--[[
 * Normalizes a path to the gmod file system
 * sOrg > The path to be checked and converted
 * fP   > Flag if the `sP` is relative to the data folder
 * sP   > Converted path for accessing the data folder
 * oP   > Original converted path relative to the game folder
]]
function luapad.GetPath(sOrg)
  local tP, fP, sP, oP = PATPATH_CONVERT
  local sD = (table.concat(GLOB_CONFIG.DATADR))
  local sB = tostring(sOrg or sD)
        sB = ((sB == "") and sD or sB)
  -- Copy of the path origin and convert it
  for iP = 1, #tP do
    sB = string.gsub(sB, unpack(tP[iP]))
  end
  -- Check if we are in the data/ folder and remove
  fP, sP, oP = false, sB.."/", sB.."/"
  -- Is the path is relative to the data folder
  if(string.find(sP, tP.Sors[1]) == 1) then
    fP, sP = true, string.gsub(sP, unpack(tP.Sors))
  end
  -- Return the normalized path and flag
  return fP, sP, oP
end

function luapad.Clear()
  if(SERVER) then return end
  if(IsValid(luapad.Frame)) then
    luapad.Frame:Close()
  end
  if(IsValid(luapad.Frame)) then
    luapad.Frame:Remove()
  end
  luapad.Frame = nil
end

function luapad.EqualizeThemeTab(vTre, sT)
  if(SERVER) then return end
  local bSe = input.IsKeyDown(KEY_LSHIFT)
  local bSr = input.IsKeyDown(KEY_RSHIFT)
  if(not (bSe or bSr)) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local iT, pT = pS:GetTabIndex(vTre)
  if(not iT) then return end
  if(not IsValid(pT)) then return end
  -- Global theme is provided and updated
  local tI = pS:GetItems()
  local pA = pT:GetTextArea()
  local sN = pT:GetStreamInfo().Teme
  for iD = 1, #tI do
    if(iD ~= iT) then -- Our tab is updated
      local tP = tI[iD] -- Index the tab
      local cT = tP.Tab -- Refer the panel
      if(IsValid(cT)) then -- Apply theme
        local cA = cT:GetTextArea()
        cA:SetThemeArea(pA)
      end
    end
  end
  if(isstring(sT) and luapad.IsHere(sT)) then
    RunConsoleCommand(VAR_THM:GetName(), sT)
    luapad.SetStatus("luapad.theme.global", "STAT_OK", sN)
  else
    luapad.SetStatus("luapad.theme.all_tabs", "STAT_OK", sN)
  end
end

function luapad.SaveTabs()
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local tN, tW = GLOB_CONFIG.SAVTNS, {}
  local tI = pS:GetItems()
  local aT, nI = pS:GetActiveTab(), #tI
  local sEx = GLOB_CONFIG.DELIMS.I
  if(nI == 0) then -- There is nothing to export. Report OK an bail out
    luapad.SetStatus("luapad.tabs.export_ne", "STAT_OK")
    return -- No need to process everything else when there is no file
  end
  for iD = 1, nI do
    local tP = tI[iD]
    local pT = tP.Tab
    if(IsValid(pT)) then
      local tS, tO = pT:GetStreamInfo(), {}
      for iN = 1, #tN do
        local sI = tN[iN]
        local vV = tS[sI] -- Booleans are stored as text
        local sV = ((vV == nil) and "" or tostring(vV))
        if(pT == aT and iN == 1) then
          sV = "*" .. sV -- Concat an asterisk
        end -- Active tab is marked with asterisk
        table.insert(tO, sV) -- Register value
      end -- Insert generated table in the output
      table.insert(tW, table.concat(tO, sEx))
    end
  end
  -- Generate a tabs save configuration file
  local tB, tS = GLOB_CONFIG.DATADR, GLOB_CONFIG.SAVTAB
  local sD, sP, sN = table.concat(tB), unpack(tS)
  local bB, sB, oB = luapad.GetPath(sD..sP)
  if(not bB) then  -- File not found then bail out
    luapad.SetStatus("luapad.tabs.export_na", "STAT_ER", oB, sN)
    return -- No need to process everything else when there is no file
  end
  if(not file.IsDir(sB, "DATA")) then file.CreateDir(sB) end
  file.Write(sB..sN, table.concat(tW, "\n"))
  luapad.SetStatus("luapad.tabs.export_ok", "STAT_OK", oB, sN)
end

function luapad.LoadTabs()
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  -- Read the saved tabs file and load the related files
  local tB, tS = GLOB_CONFIG.DATADR, GLOB_CONFIG.SAVTAB
  local sD, sP, sN = table.concat(tB), unpack(tS)
  local bB, sB, oB = luapad.GetPath(sD..sP)
  if(not bB) then  -- File not found then bail out
    luapad.SetStatus("luapad.tabs.import_na", "STAT_ER", oB, sN)
    return -- No need to process everything else when there is no file
  end
  if(not file.IsDir(sB, "DATA")) then file.CreateDir(sB) end
  local sF = file.Read(sB..sN, "DATA")
  if(not sF) then  -- File not found then bail out
    luapad.SetStatus("luapad.tabs.import_miss", "STAT_ER", oB, sN)
    return -- No need to process everything else when there is no file
  end
  luapad.CloseTabAll() -- The * symbol is invalid for a file name
  local tD = GLOB_CONFIG.DELIMS
  local tW, aT = tD.N:Explode(sF, true), nil
  for iD = 1, #tW do -- Basically we have one tab on one line
    local tO = tD.I:Explode(tW[iD]) -- Empty lines are excluded
    local bA = (string.sub(tO[1], 1, 1) == "*") -- File name starts with * when active
    if(bA) then tO[1] = string.sub(tO[1], 2, -1) end
    local bB, sB, oB, pT = luapad.GetPath(tO[2])
    if(tO[1] ~= "" and tO[2] ~= "") then -- No name to identify the file
      if(bB) then -- Load a tab relative to the data folder
        pT = luapad.AddTab(tO[1], file.Read(sB..tO[1], "DATA"), oB, unpack(tO, 3))
      else -- Load a tab relative to the game folder
        pT = luapad.AddTab(tO[1], file.Read(oB..tO[1], "GAME"), oB, unpack(tO, 3))
      end -- Store the last tab found as active tab reference
      aT = ((bA and IsValid(pT)) and pT or aT)
    end
  end
  -- If a tab is marked as active set the last one marked
  if(aT and IsValid(aT)) then
    pS:SetActiveTab(aT)
    pS:SetActiveTabToTitle()
  end
  luapad.SetStatus("luapad.tabs.import_ok", "STAT_OK", oB, sN)
end

function luapad.Toggle()
  if(SERVER or not canUserAccess(LocalPlayer())) then return end

  if(IsValid(luapad.Frame)) then
    if(luapad.debugmode) then
      luapad.Frame:Close()
      luapad.Frame = nil
    else
      luapad.Frame:SetVisible(not luapad.Frame:IsVisible())
      return
    end
  end

  -- Build it, if it doesn't exist
  local nW, nH = ScrW(), ScrH()
  luapad.Frame = vgui.Create("DFrame")
  if(not IsValid(luapad.Frame)) then
    luapad.SetConsole("Failed creating the main frame!", "STAT_ER"); return
  end
  local mB = GLOB_CONFIG.PANLSZ
  local mR = (1 - mB) / 2
  local sW, sH = mB * nW, mB * nH
  local pW, pH = mR * nW, mR * nH
  luapad.Frame:SetSize(sW, sH)
  luapad.Frame:SetPos(pW, pH)
  luapad.Frame:SetTitle(GLOB_CONFIG.ADDONN[1])
  luapad.Frame:SetVisible(true)
  luapad.Frame:ShowCloseButton(true)
  luapad.Frame:SetIcon(luapad.ToIcon("application_osx_terminal"))
  function luapad.Frame:CloseSettings()
    -- Remove the open settings for user
    if(IsValid(luapad.UserSetting)) then
      luapad.UserSetting:Close()
    end
    if(IsValid(luapad.UserSetting)) then
      luapad.UserSetting:Remove()
    end; luapad.UserSetting = nil
    -- Remove the open settings for admin
    if(IsValid(luapad.AdminSetting)) then
      luapad.AdminSetting:Close()
    end
    if(IsValid(luapad.AdminSetting)) then
      luapad.AdminSetting:Remove()
    end; luapad.AdminSetting = nil
  end
  -- Configure debug mode panel close
  if(luapad.debugmode) then
    luapad.Frame:SetDeleteOnClose(true)
    function luapad.Frame:OnClose()
      self:SetVisible(false)
      self:CloseSettings()
      luapad.SaveTabs()
    end
  else
    luapad.Frame:SetDeleteOnClose(false)
    function luapad.Frame:OnClose()
      self:SetVisible(true)
      self:CloseSettings()
      luapad.SaveTabs()
      luapad.Toggle()
    end -- Thanks Microosoft -SparkZ
  end

  luapad.Frame:MakePopup()

  luapad.Toolbar = vgui.Create("DIconLayout", luapad.Frame)
  if(not IsValid(luapad.Toolbar)) then
    luapad.SetConsole("Failed creating an icon layout!", "STAT_ER")
    luapad.Frame:Remove(); return
  end
  luapad.Toolbar:SetPos(5, 30)
  luapad.Toolbar:SetSize(luapad.Frame:GetWide() - 6, 25)
  luapad.Toolbar:SetSpaceX(5)
  luapad.Toolbar:SetSpaceY(5)
  luapad.Toolbar:SetLayoutDir(TOP)
  luapad.Toolbar:DockPadding(2,2,2,2)
  luapad.Toolbar:Dock(TOP)
  luapad.Toolbar:SetStretchWidth(true)
  luapad.Toolbar:SetStretchHeight(false)

  local nX, nY = luapad.Toolbar:GetPos()
  local nW, nH = luapad.Toolbar:GetSize()
  local oW, oH = luapad.Frame:GetSize()
  luapad.PropertySheet = vgui.Create("DPropertySheet", luapad.Frame)
  if(not IsValid(luapad.PropertySheet)) then
    luapad.SetConsole("Failed creating a property sheet!", "STAT_ER")
    luapad.Frame:Remove(); return
  end
  luapad.PropertySheet:SetPos(5, nY + nH + 15)
  luapad.PropertySheet:SetSize(oW - 6, oH - 80)
  luapad.PropertySheet:SetPadding(2)
  luapad.PropertySheet:SetFadeTime(0)
  luapad.PropertySheet:DockPadding(2,2,2,2)
  luapad.PropertySheet:Dock(TOP)

  function luapad.PropertySheet:OnActiveTabChanged(pO, pN)
    local sN = GLOB_CONFIG.ADDONN[1]
    if(IsValid(pN)) then
      local tS = pN:GetPanel():GetStreamInfo()
      local sA = GLOB_CONFIG.FFDRPT:format(tS.Path, tS.Name)
      luapad.Frame:SetTitle(sN .. " - " .. sA)
    elseif(IsValid(pO)) then
      local tS = pO:GetPanel():GetStreamInfo()
      local sA = GLOB_CONFIG.FFDRPT:format(tS.Path, tS.Name)
      luapad.Frame:SetTitle(sN .. " - " .. sA)
    else
      local pA = self:GetTabSwitch()
      if(not IsValid(pA)) then return end
      local tS = pA:GetPanel():GetStreamInfo()
      local sA = GLOB_CONFIG.FFDRPT:format(tS.Path, tS.Name)
      luapad.Frame:SetTitle(sN .. " - " .. sA)
    end
  end

  function luapad.PropertySheet:SetActiveTabToTitle()
    local pA = self:GetActiveTab()
    if(not IsValid(pA)) then return end
    local sN = GLOB_CONFIG.ADDONN[1]
    local tS = pA:GetPanel():GetStreamInfo()
    local sA = GLOB_CONFIG.FFDRPT:format(tS.Path, tS.Name)
    luapad.Frame:SetTitle(sN .. " - " .. sA)
  end

  function luapad.PropertySheet:GetTabIndex(vTre, iOrg, bNop)
    if(IsValid(vTre)) then -- Valid panel
      local tI = self:GetItems()
      local iS = math.max((tonumber(iOrg) or 1), 1)
      local iE = #tI; if(iE == 0) then return nil end
      for iT = iS, iE do -- Try to match reference
        local tP = tI[iT] -- Try to index the item
        local vT = tP.Tab -- Try to index the tab
        local bT = IsValid(vT) -- Validate tab entry
        if(bT and vT == vTre) then return iT, vT end
      end; return nil -- Tab is not found in items
    elseif(isnumber(vTre)) then -- Tab index
      local iT = math.floor(vTre)
      if(iT <= 0) then return nil end
      local tI = self:GetItems() -- Read items
      local tP = tI[iT] -- Try to index the item
      if(not tP) then return nil end
      local vT = tP.Tab -- Try to index the tab
      if(not IsValid(vT)) then return nil end
      return iT, vT -- Return tab and index
    elseif(isstring(vTre)) then -- Tab index
      if(vTre == "") then return end -- Empty string
      local tI = self:GetItems() -- Loop the tab items
      local iS = math.max((tonumber(iOrg) or 1), 1)
      local iE = #tI; if(iE == 0) then return nil end
      for iT = iS, iE do -- Try to match some info string
        local tP = tI[iT] -- Try to index the item
        local vT = tP.Tab -- Try to index the tab
        if(IsValid(vT)) then -- Only check valid tabs
          local tS = vT:GetStreamInfo() -- Read stream info
          local sO = tS.Path .. tS.Name -- Generate file origin
          local sN, sT = tS.Name, tS.Term -- Extract term and name
          if(sT and sT:find(vTre, 1, bNop)) then return iT, vT end
          if(sO and sO:find(vTre, 1, bNop)) then return iT, vT end
          if(sN and sN:find(vTre, 1, bNop)) then return iT, vT end
        end -- This tab did not match the provided string
      end; return nil -- Tab is not found in items
    else return nil end
  end

  function luapad.PropertySheet:GetTabSwitch(vTre, ...)
    if(luapad.IsHere(vTre)) then -- There is an argument
      local iT, pT = self:GetTabIndex(vTre, ...)
      if(not iT) then return nil end
      return pT -- The argument is validated
    else
      local pT = self:GetActiveTab()
      if(not IsValid(pT)) then return nil end
      return pT -- No argument use active
    end
  end

  local oW, oH = luapad.Frame:GetSize()
  luapad.Statusbar = vgui.Create("DIconLayout", luapad.Frame)
  if(not IsValid(luapad.Statusbar)) then
    luapad.SetConsole("Failed creating status bar!", "STAT_ER")
    luapad.Frame:Remove(); return
  end
  luapad.Statusbar:SetPos(3, oH - 22)
  luapad.Statusbar:SetSize(oW - 6, 22)
  luapad.Statusbar:SetSpaceX(1)
  luapad.Statusbar:SetSpaceY(1)
  luapad.Statusbar:SetLayoutDir(LEFT)
  luapad.Statusbar:SetStretchWidth(true)
  luapad.Statusbar:SetStretchHeight(false)
  luapad.Statusbar.PerformLayout = luapad.Toolbar.PerformLayout
  luapad.Statusbar:DockMargin(5,5,5,5)
  luapad.Statusbar:DockPadding(2,2,2,2)
  luapad.Statusbar:Dock(TOP)
  luapad.Statusbar:InvalidateLayout(true)

  luapad.AddToolbarItem("New (CTRL + N) / Active tab origin", "page_add"   , luapad.NewTab    , luapad.NewTabActive)
  luapad.AddToolbarItem("Open (CTRL + O) / Open file menu"  , "folder_page", luapad.OpenScript, luapad.OpenBrowseMenu)
  luapad.AddToolbarItem("Save (CTRL + S) / Save all tabs"   , "disk"       , luapad.SaveScript, luapad.SaveAll)
  luapad.AddToolbarItem("Save As (CTRL + ALT + S)"          , "page_save"  , luapad.SaveAsScript)
  luapad.AddToolbarSpacer()
  luapad.AddToolbarItem("Execute / Execute menu", "script_lightning", luapad.RunScriptClient , luapad.OpenExecuteMenu)
  luapad.AddToolbarItem("Refresh / Refresh menu", "page_refresh"    , luapad.RefreshTabActive, luapad.OpenRefreshMenu)
  luapad.AddToolbarItem("Hex view / Hex panel"  , "application_xp_terminal", luapad.SetHexMode, luapad.OpenHex)
  luapad.AddToolbarItem("Close / Close menu"    , "page_delete"     , luapad.CloseTabActive  , luapad.OpenCloseMenu) 
  luapad.AddToolbarSpacer()
  luapad.AddToolbarItem("Settings user / Settings admin", "cog", luapad.OpenSettingsUser, luapad.OpenSettingsAdmin)
  luapad.AddToolbarItem("Change font / Font menu", "style", luapad.SetFontEntry, luapad.OpenFontMenu)
  luapad.AddToolbarItem("Apply theme / Theme menu", "folder_palette", luapad.SetThemeEntry, luapad.OpenThemeMenu)
  luapad.AddToolbarItem("Load tabs / Save tabs"   , "briefcase" , luapad.LoadTabs, luapad.SaveTabs)

  if (file.Exists(GLOB_CONFIG.DATADR[2]..table.concat(GLOB_CONFIG.SAVTAB), "DATA")) then
    luapad.LoadTabs()
  elseif (file.Exists(GLOB_CONFIG.DATADR[2].."welcome.txt", "DATA")) then
    luapad.AddTab("welcome.txt", file.Read(GLOB_CONFIG.DATADR[2].."welcome.txt", "DATA"), table.concat(GLOB_CONFIG.DATADR), nil, "bell")
  else
    luapad.NewTab()
  end

  luapad.PropertySheet:InvalidateLayout(true)
  luapad.Toolbar:InvalidateLayout(true)
end

--[[
 * This can add a custom item to the toolbar that adds custom behavior
 * vTip      > Tooltip used for help text
 * sIco      > Image icon to be displayed with
 * act(LRMD) > Action functions done by the user mouse
]]
function luapad.AddToolbarItem(vTip, sIco, actL, actR, actM, actD)
  if(SERVER) then return end

  local pB = luapad.Toolbar
  if(not IsValid(pB)) then return end

  local pBut, nS = pB:Add("DImageButton"), 22
  if(not IsValid(pBut)) then return end
  -- Configure image and help text
  pBut:SetImage(luapad.ToIcon(sIco or "lightning"))
  if(luapad.IsHere(vTip)) then pBut:SetTooltip(tostring(vTip)) end
  pBut:SetSize(nS, nS) -- Make the button a square image that runs functions
  -- Do not pass the button reference here unless the button must be changed
  if(actL) then
    function pBut:DoClick()
      local bS, sE = pcall(actL); if(not bS) then
        luapad.SetStatus("luapad.toolbar.lclick_err", "STAT_ER", pBut:GetTooltip(), sE) end
    end
  end
  if(actR) then
    function pBut:DoRightClick()
      local bS, sE = pcall(actR); if(not bS) then
        luapad.SetStatus("luapad.toolbar.rclick_err", "STAT_ER", pBut:GetTooltip(), sE) end
    end
  end
  if(actM) then
    function pBut:DoMiddleClick()
      local bS, sE = pcall(actM); if(not bS) then
        luapad.SetStatus("luapad.toolbar.mclick_err", "STAT_ER", pBut:GetTooltip(), sE) end
    end
  end
  if(actD) then
    function pBut:DoDoubleClick()
      local bS, sE = pcall(actD); if(not bS) then
        luapad.SetStatus("luapad.toolbar.dclick_err", "STAT_ER", pBut:GetTooltip(), sE) end
    end
  end

  return pBut
end

function luapad.AddToolbarSpacer()
  if(SERVER) then return end

  local pLab = luapad.Toolbar:Add("DLabel")
  if(not IsValid(pLab)) then return end

  pLab:SetText(" "..GLOB_CONFIG.DELIMS.V.." ")
  pLab:SizeToContents()

  return pLab
end

--[[
 * Closes a tab via term, name or full path
 * Closes only one tab if matched
]]
function luapad.CloseTabName(name, nopat)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  -- Check the property sheet tab
  local tI = pS:GetItems()
  local nI = #tI
  if(nI == 0) then -- Is there anything to close
    return -- There is nothing to close currently
  else -- At least one tab is available check its info
    local sT = tostring(name or "")
    local iT, pT = pS:GetTabIndex(sT, 1, nopat)
    if(not iT) then return end -- No such tab do nothing
    if(nI > 1) then
      pS:CloseTab(pT, true)
    else
      luapad.CloseTabAll()
    end
    pS:InvalidateLayout()
  end
end

--[[
 * Closes the tab by view panel reference
 * vTre > The tab reference that must be closed
]]
function luapad.CloseTabView(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT, pT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  -- Avoid triggering active tab close
  local aT = pS:GetActiveTab()
  if(aT == pT) then
    luapad.CloseTabActive()
    return
  end

  local tI = pS:GetItems()

  if(#tI == 1) then
    luapad.CloseTabAll()
  else
    pS:CloseTab(pT, true)
  end

  pS:InvalidateLayout()
end

--[[
 * Closes all tabs to the left
 * No tabs are found the index is empty
 * vTre > The tab to use as reference
 * bInc > Close also the reference tab
]]
function luapad.CloseTabLeft(vTre, bInc)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end
  if(not bInc) then iT = iT - 1 end
  local tI = pS:GetItems()
  if(iT <= 0) then return end
  -- Calculated closed tabs count
  local cT, nT = tI[1].Tab, iT
  -- Close all to the left including last
  if(iT == #tI) then
    luapad.CloseTabAll(); return
  end
  pS:SetActiveTab(tI[iT + 1].Tab)
  -- Clear all inactive tabs
  while(tI[1] and IsValid(cT)) do
    -- Remove a tab and register it
    pS:CloseTab(cT, true); nT = nT - 1
    if(nT <= 0) then break end
    cT = tI[1].Tab
  end
end

--[[
 * Closes all tabs to the right
 * No tabs are found the index is empty
 * vTre > The tab to use as reference
 * bInc > Close also the reference tab
]]
function luapad.CloseTabRight(vTre, bInc)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end
  if(not bInc) then iT = iT + 1 end
  local tI = pS:GetItems()
  if(iT > #tI) then return end
  -- Calculated closed tabs count
  local nT = (#tI - iT + 1)
  -- Close all to the right including 1-st
  if(iT == 1) then
    luapad.CloseTabAll(); return
  end
  pS:SetActiveTab(tI[iT - 1].Tab)
  -- Clear all inactive tabs
  local cT = tI[iT].Tab
  while(tI[iT] and IsValid(cT) and nT > 0) do
    -- Remove a tab and register it
    pS:CloseTab(cT, true); nT = nT - 1
    if(nT <= 0) then break end
    cT = tI[iT].Tab
  end
end

--[[
 * Closes the active tab
]]
function luapad.CloseTabActive()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local tI = pS:GetItems()
  local nT = #tI

  if(nT == 0) then
    return
  elseif(nT == 1) then
    luapad.CloseTabAll()
  else
    local aT = pS:GetActiveTab()
    local iT = pS:GetTabIndex(aT)

    if(not IsValid(aT)) then return end
    if(not iT) then return end

    if(iT == 1) then
      pS:SetActiveTab(tI[2].Tab)
    else -- Avoid triggering active tab close
      pS:SetActiveTab(tI[iT - 1].Tab)
    end

    pS:CloseTab(aT, true)
    pS:InvalidateLayout()
  end
end

--[[
 * Closes Other tabs
 * vTre > The tab that must remain open
]]
function luapad.CloseTabOther(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  luapad.CloseTabLeft(vTre)
  luapad.CloseTabRight(vTre)
end

--[[
 * Closes all the tabs
]]
function luapad.CloseTabAll()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  pS:Clear() -- Clear title to no file
  luapad.Frame:SetTitle(GLOB_CONFIG.ADDONN[1])
end

--[[
 * Reads the current file date/time in format
 * vTre > The tab reference that must be closed
]]
function luapad.GetTimeTabView(sFmt, vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT, pT = pS:GetTabIndex(vTre)
  if(not iT) then return end
  if(not IsValid(pT)) then return end

  local tS = pT:GetStreamInfo()
  local sP, sN = tS.Path, tS.Name
  local bB, sB, oB = luapad.GetPath(sP)
  local sF = (bB and sB..sN or oB..sN)
  local sO = (bB and "DATA" or "GAME")
  return os.date(sFmt, file.Time(sF, sO))
end

--[[
 * Reads the current file size in bytes
 * vTre > The tab reference that must be closed
]]
function luapad.GetSizeTabView(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT, pT = pS:GetTabIndex(vTre)
  if(not iT) then return end
  if(not IsValid(pT)) then return end

  local tS = pT:GetStreamInfo()
  local sP, sN = tS.Path, tS.Name
  local bB, sB, oB = luapad.GetPath(sP)
  local sF = (bB and sB..sN or oB..sN)
  local sO = (bB and "DATA" or "GAME")
  return file.Size(sF, sO)
end

--[[
 * Attaches the view options to a tab menu
 * pMenu > The sub-menu being populated
 * vTre  > The tab the options apply to
]]
local function luapadAttachSettingMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA, pO = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  -- Trim trailing or leading spaces
  pO = pMenu:AddOption("Trim spaces", function()
    local bSe = input.IsKeyDown(KEY_LSHIFT)
    local bSr = input.IsKeyDown(KEY_RSHIFT)
    pA:TrimSpaces(bSe or bSr)
  end)
  pO:SetImage(luapad.ToIcon("textfield_rename"))
  pO:SetTooltip("Trims trailing spaces. Hold Shift to trim the leading spaces")
  pO = pMenu:AddOption("Adjust gutter", function()
    local iG = pA:GetGutterWidth()
    local bSe = input.IsKeyDown(KEY_LSHIFT)
    local bSr = input.IsKeyDown(KEY_RSHIFT)
    iG = iG + ((bSe or bSr) and -1 or 1)
    pA:SetGutterWidth(iG)
    pA:GetStreamInfo().Gwid = pA:GetGutterWidth()
  end)
  pO:SetImage(luapad.ToIcon("application_side_expand"))
  pO:SetTooltip("Increases the gutter width. Hold Shift to decreases it")
  -- Show paragraph is disabled by default
  pMenu:AddOption("Show paragraph", function()
    pA:SetShowParagraph(not pA:GetShowParagraph())
    pA:GetStreamInfo().Shpg = pA:GetShowParagraph()
  end):SetImage(luapad.ToIcon(pA:GetShowParagraph() and "note_go" or "note"))
  -- Force it to insert tabs instead of spaces
  pMenu:AddOption("Insert tab stop", function()
    pA:SetTabInsert(not pA:GetTabInsert())
    pT:GetStreamInfo().Tabi = pA:GetTabInsert()
  end):SetImage(luapad.ToIcon(pA:GetTabInsert() and "tab_go" or "tab"))
  -- Enable word wrap only if the rows are long. Disabled by default
  pMenu:AddOption("Word wrap", function()
    pA:SetWordWrap(not pA:GetWordWrap())
    pT:GetStreamInfo().Wrap = pA:GetWordWrap()
  end):SetImage(luapad.ToIcon(pA:GetWordWrap() and "book_go" or "book"))
end

--[[
 * Adjusts the font size for the tabs
]]
local function luapadAttachFontMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local iF, tF, iD = pA:GetFontInfo()
  pMenu:AddOption("Default", function()
    local tS = pT:GetStreamInfo()
    pA:SetFontInfo(iD)
    tS.Font = pA:GetFontInfo()
    RunConsoleCommand(VAR_FSZ:GetName(), tS.Font)
  end):SetImage(luapad.ToIcon("shape_square_key"))
  -- Add font size options
  if(iF <= 0 or #tF == 0) then return end
  local pIn, pOp = pMenu:AddSubMenu("Sizes")
  if(not IsValid(pIn)) then return end
  pOp:SetIcon(luapad.ToIcon("text_uppercase"))
  for iS = 1, #tF do -- List all available sizes
    local sI = (iS ~= iF) and "shape_square" or "shape_square_go"
    pIn:AddOption(tostring(tF[iS]), function()
        local tS = pT:GetStreamInfo()
        pA:SetFontInfo(iS) -- Current size will have an arrow
        tS.Font = pA:GetFontInfo()
        RunConsoleCommand(VAR_FSZ:GetName(), tS.Font)
      end):SetImage(luapad.ToIcon(sI))
  end
end

--[[
 * Attaches a theme files list to a menu
]]
local function luapadAttachThemeMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local tD = GLOB_CONFIG.THMDEF
  local tT = GLOB_CONFIG.TEMSRC
  -- Export the current theme to a file
  pMenu:AddOption("Export", function()
    luapad.ShowConfirmDialog(
      "You are about to save a theme under ["..tD[1].."], please enter the desired name.",
      tD[2],
      function(sName)
        -- Configure parameters
        local tV = GLOB_CONFIG.VALDFS
        local sN = string.GetFileFromFilename(sName)
        -- Perform parameter check
        if(not luapad.IsHere(sN)) then
          luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
          return
        end
        if(not luapad.IsPath(sN)) then
          luapad.SetStatus("luapad.name.reserved", "STAT_ER", sN)
          return
        end
        if(sN:match(tV[1])) then
          luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
          return
        end
        -- Everything is valid so write the theme
        luapad.SaveThemeFile(pT, sN)
      end, nil, "Save", "Cancel"
    )
  end):SetImage(luapad.ToIcon("picture_save"))
  -- Invert theme custom colors
  pMenu:AddOption("Invert", function()
    local sB = pT:GetStreamInfo().Teme
    local bI, sI, sT = luapad.DecodeTheme(sB)
    local sD = luapad.EncodeTheme((not bI), sI, sT)
    pT:GetTextArea():SetThemeInvert()
    pT:GetStreamInfo().Teme = sD
    luapad.EqualizeThemeTab(pT, sD)
  end):SetImage(luapad.ToIcon("contrast"))
  -- Update theme global variable
  pMenu:AddOption("Update", function()
    local sB = pT:GetStreamInfo().Teme
    local bI, sI, sT = luapad.DecodeTheme(sB)
    local sD = luapad.EncodeTheme(bI, sI, sT)
    RunConsoleCommand(VAR_THM:GetName(), sD)
    luapad.SetStatus("luapad.theme.global", "STAT_OK", sD)
  end):SetImage(luapad.ToIcon("paintbrush"))
  -- Attach default theme control options
  local pIn, pOp = pMenu:AddSubMenu("Default")
  if(not IsValid(pIn)) then return end
  pOp:SetIcon(luapad.ToIcon("report_picture"))
  pIn:AddOption("Light",
    function() local sD = "XX"
      pT:GetTextArea():SetThemeDefault(false, false)
      pT:GetStreamInfo().Teme = sD
      luapad.EqualizeThemeTab(pT, sD)
    end):SetImage(luapad.ToIcon("picture"))
  pIn:AddOption("Dark",
    function() local sD = "VX"
      pT:GetTextArea():SetThemeDefault(true, false)
      pT:GetStreamInfo().Teme = sD
      luapad.EqualizeThemeTab(pT, sD)
    end):SetImage(luapad.ToIcon("picture"))
  pIn:AddOption("Light bold",
    function() local sD = "XV"
      pT:GetTextArea():SetThemeDefault(false, true)
      pT:GetStreamInfo().Teme = sD
      luapad.EqualizeThemeTab(pT, sD)
    end):SetImage(luapad.ToIcon("photo"))
  pIn:AddOption("Dark bold",
    function() local sD = "VV"
      pT:GetTextArea():SetThemeDefault(true, true)
      pT:GetStreamInfo().Teme = sD
      luapad.EqualizeThemeTab(pT, sD)
    end):SetImage(luapad.ToIcon("photo"))
  -- Update the theme via a skin
  local pIn, pOp = pMenu:AddSubMenu("Skin")
  if(not IsValid(pIn)) then return end
  pOp:SetIcon(luapad.ToIcon("picture_key"))
  local tS = derma.GetSkinTable()
  for sS, vS in pairs(tS) do
    pIn:AddOption(tostring(sS),
      function()
        local sD = luapad.EncodeTheme(false, tT.S, sS)
        luapad.SetThemeSkin(pT, vS, sS)
        pT:GetStreamInfo().Teme = sD
        luapad.EqualizeThemeTab(pT, sD)
      end):SetImage(luapad.ToIcon("palette"))
  end
  -- Update the theme via a file luapad/theme/*.txt
  local tF = file.Find(GLOB_CONFIG.THMDEF[1].."*.txt", "DATA")
  if(not tF) then return end -- No files were added
  if(#tF == 0) then return end -- An empty file table
  local pIn, pOp = pMenu:AddSubMenu("File")
  pOp:SetIcon(luapad.ToIcon("picture_go"))
  if(not IsValid(pIn)) then return end
  for iF = 1, #tF do -- Loop and add al files to the menu
    local vF = tF[iF]:gsub("%..*$", "")
    if(luapad.IsHere(vF)) then
      pIn:AddOption(vF,
        function() --
          local sD = luapad.EncodeTheme(false, tT.F, vF)
          luapad.SetThemeFile(pT, vF)
          pT:GetStreamInfo().Teme = sD
          luapad.EqualizeThemeTab(pT, sD)
        end):SetImage(luapad.ToIcon("palette"))
    end
  end
end

--[[
 * Attaches a copy menu to context
 * Nothing will change the active tab
 * vTre > The tab index to copy
]]
local function luapadAttachCopyMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pMenu:AddOption("Name", function()
    SetClipboardText(pT:GetStreamInfo().Name)
  end):SetImage(luapad.ToIcon("page_green"))
  pMenu:AddOption("Label", function()
    local tS = pT:GetStreamInfo()
    SetClipboardText(tS.Term or tS.Name)
  end):SetImage(luapad.ToIcon("tag_green"))
  pMenu:AddOption("Path", function()
    SetClipboardText(pT:GetStreamInfo().Path)
  end):SetImage(luapad.ToIcon("folder"))
  pMenu:AddOption("Full", function()
    local tS = pT:GetStreamInfo()
    SetClipboardText(tS.Path .. tS.Name)
  end):SetImage(luapad.ToIcon("folder_page"))
  pMenu:AddOption("Theme", function()
    SetClipboardText(pT:GetStreamInfo().Teme)
  end):SetImage(luapad.ToIcon("palette"))
  pMenu:AddOption("Date", function()
    local sF = GLOB_CONFIG.TIMSFM.D
    SetClipboardText(luapad.GetTimeTabView(sF, pT))
  end):SetImage(luapad.ToIcon("calendar"))
  pMenu:AddOption("Time", function()
    local sF = GLOB_CONFIG.TIMSFM.T
    SetClipboardText(luapad.GetTimeTabView(sF, pT))
  end):SetImage(luapad.ToIcon("clock"))
  pMenu:AddOption("Size", function()
    SetClipboardText(luapad.GetSizeTabView(pT))
  end):SetImage(luapad.ToIcon("drive"))
  pMenu:AddOption("Index", function()
    local pS = pT:GetPropertySheet()
    local iT = pS:GetTabIndex(pT)
    SetClipboardText(tostring(iT or "N/A"))
  end):SetImage(luapad.ToIcon("key"))
end

--[[
 * Attaches a file menu to context
 * Nothing will change the active tab
 * vTre > The tab index to manipulate
]]
local function luapadAttachFileMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pMenu:AddOption("New" , function()
    local tS = pT:GetStreamInfo()
    luapad.NewTab(nil, tS.Path)
  end):SetImage(luapad.ToIcon("page_add"))
  pMenu:AddOption("Open", function()
    local tS = pT:GetStreamInfo()
    luapad.OpenScript(tS.Path)
  end):SetImage(luapad.ToIcon("folder_page"))
  pMenu:AddOption("Save", function()
    luapad.SaveScript(pT)
  end):SetImage(luapad.ToIcon("disk"))
  pMenu:AddOption("Save As", function()
    luapad.SaveAsScript(pT)
  end):SetImage(luapad.ToIcon("page_save"))
  pMenu:AddOption("Delete", function()
    luapad.DeleteScript(pT)
  end):SetImage(luapad.ToIcon("page_delete"))
end

--[[
 * Attaches a refresh menu to context
 * Nothing will change the active tab
 * vTre > The tab index to refresh
]]
local function luapadAttachRefreshMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pMenu:AddOption("This", function()
    luapad.RefreshTabView(pT)
  end):SetImage(luapad.ToIcon("arrow_down"))
  pMenu:AddOption("Active", function()
    luapad.RefreshTabActive()
  end):SetImage(luapad.ToIcon("arrow_refresh"))
  pMenu:AddOption("Right", function()
    luapad.RefreshTabRight(pT)
  end):SetImage(luapad.ToIcon("arrow_right"))
  pMenu:AddOption("Left", function()
    luapad.RefreshTabLeft(pT)
  end):SetImage(luapad.ToIcon("arrow_left"))
  pMenu:AddOption("Right (+)", function()
    luapad.RefreshTabRight(pT, true)
  end):SetImage(luapad.ToIcon("arrow_turn_right"))
  pMenu:AddOption("Left (+)", function()
    luapad.RefreshTabLeft(pT, true)
  end):SetImage(luapad.ToIcon("arrow_turn_left"))
  pMenu:AddOption("Others", function()
    luapad.RefreshTabOther(pT)
  end):SetImage(luapad.ToIcon("arrow_out"))
  pMenu:AddOption("All", function()
    luapad.RefreshTabAll()
  end):SetImage(luapad.ToIcon("arrow_in"))
end

--[[
 * Attaches run script menu to context
 * Nothing will change the active tab
 * vTre > The tab index to run
]]
local function luapadAttachExecuteMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pMenu:AddOption("Client", function()
    luapad.RunScriptClient(pT)
  end):SetImage(luapad.ToIcon("user_go"))
  pMenu:AddOption("Server", function()
    luapad.RunScriptServer(pT)
  end):SetImage(luapad.ToIcon("server_go"))
  pMenu:AddOption("Shared", function()
    luapad.RunScriptClient(pT)
    luapad.RunScriptServer(pT, true)
  end):SetImage(luapad.ToIcon("computer_go"))
  pMenu:AddOption("Broadcast", function()
    luapad.RunScriptBroadcast(pT)
  end):SetImage(luapad.ToIcon("feed_go"))
end

--[[
 * Attaches a close menu to context
 * vTre > The tab index to close
]]
local function luapadAttachCloseMenu(pMenu, vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  if(not IsValid(pMenu)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pMenu:AddOption("This", function()
    luapad.CloseTabView(pT)
  end):SetImage(luapad.ToIcon("arrow_down"))
  pMenu:AddOption("Active", function()
    luapad.CloseTabActive()
  end):SetImage(luapad.ToIcon("arrow_refresh"))
  pMenu:AddOption("Right", function()
    luapad.CloseTabRight(pT)
  end):SetImage(luapad.ToIcon("arrow_right"))
  pMenu:AddOption("Left", function()
    luapad.CloseTabLeft(pT)
  end):SetImage(luapad.ToIcon("arrow_left"))
  pMenu:AddOption("Right (+)", function()
    luapad.CloseTabRight(pT, true)
  end):SetImage(luapad.ToIcon("arrow_turn_right"))
  pMenu:AddOption("Left (+)", function()
    luapad.CloseTabLeft(pT, true)
  end):SetImage(luapad.ToIcon("arrow_turn_left"))
  pMenu:AddOption("Others", function()
    luapad.CloseTabOther(pT)
  end):SetImage(luapad.ToIcon("arrow_out"))
  pMenu:AddOption("All", function()
    luapad.CloseTabAll()
  end):SetImage(luapad.ToIcon("arrow_in"))
end

--[[
 * Refreshes all the tabs on name
]]
function luapad.RefreshTabName(name, nopat)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  -- Check the property sheet tab
  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  -- Is there anything to refresh
  if(nI == 0) then return end
  -- At least one tab is available check its info
  local sT = tostring(name or "")
  local iT, pT = pS:GetTabIndex(sT, 1, nopat)
  if(not iT) then return end -- No such tab do nothing
  while(iT and IsValid(pT)) do
    local tS = pT:GetStreamInfo()
    local sD, sN = tS.Path, tS.Name
    local bB, sB, oB = luapad.GetPath(sD)
    -- Check whenever the origin is the data folder
    if(bB) then -- Others are read only and skipped
      local sF = (sB .. sN)
      local sCon = file.Read(sF, "DATA")
      if(sCon) then
        nU = nU + 1; pT:SetContents(sCon)
      else
        luapad.SetStatus("luapad.refresh.all_fail", "STAT_ER", oB, sN, nU, nI)
        return
      end -- Only the data file system can be refreshed
    end -- There is no point to refresh other file systems
    iT, pT = pS:GetTabIndex(sT, iT + 1, nopat)
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.refresh.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.refresh.all_ok", "STAT_OK", nU, nI)
  end
end

--[[
 * Refreshes a tab by a given index
 * vTre > The tab index to refresh
]]
function luapad.RefreshTabView(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT, pT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  -- Avoid triggering active tab close
  local aT = pS:GetActiveTab()
  if(aT == pT) then
    luapad.RefreshTabActive()
    return
  end

  local tS = pT:GetStreamInfo()
  local sD, sN = tS.Path, tS.Name
  local bB, sB, oB = luapad.GetPath(sD)

  if(bB) then
    local sF = (sB .. sN)
    local sCon = file.Read(sF, "DATA")
    if(sCon) then pT:SetContents(sCon)
      luapad.SetStatus("luapad.refresh.ok", "STAT_OK", oB, sN)
    else
      luapad.SetStatus("luapad.refresh.missing", "STAT_ER", oB, sN)
    end
  else
    luapad.SetStatus("luapad.refresh.readonly", "STAT_WR", oB, sN)
  end
end

--[[
 * Refreshes all tabs to the left
 * No tabs are found the index is empty
 * vTre > The tab to use as reference
 * bInc > Close also the reference tab
]]
function luapad.RefreshTabLeft(vTre, bInc)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  if(nI <= 0) then return end

  local iE = (bInc and iT or (iT - 1))

  for iR = 1, iE do
    local cT = tI[iR].Tab
    if(IsValid(cT)) then
      local tS = cT:GetStreamInfo()
      local sD, sN = tS.Path , tS.Name
      local bB, sB, oB = luapad.GetPath(sD)
      if(bB) then
        local sF = (sB .. sN)
        local sCon = file.Read(sF, "DATA")
        if(sCon) then
          nU = nU + 1; cT:SetContents(sCon)
        else
          luapad.SetStatus("luapad.refresh.all_fail", "STAT_ER", oB, sN, nU, nI)
          return
        end
      end
    end
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.refresh.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.refresh.all_ok", "STAT_OK", nU, nI)
  end
end

--[[
 * Refreshes all tabs to the right
 * No tabs are found the index is empty
 * vTre > The tab to use as reference
 * bInc > Close also the reference tab
]]
function luapad.RefreshTabRight(vTre, bInc)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  if(nI <= 0) then return end

  local iS = (bInc and iT or (iT + 1))

  for iR = iS, nI do
    local cT = tI[iR].Tab
    if(IsValid(cT)) then
      local tS = cT:GetStreamInfo()
      local sD, sN = tS.Path , tS.Name
      local bB, sB, oB = luapad.GetPath(sD)
      if(bB) then
        local sF = (sB .. sN)
        local sCon = file.Read(sF, "DATA")
        if(sCon) then
          nU = nU + 1; cT:SetContents(sCon)
        else
          luapad.SetStatus("luapad.refresh.all_fail", "STAT_ER", oB, sN, nU, nI)
          return
        end
      end
    end
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.refresh.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.refresh.all_ok", "STAT_OK", nU, nI)
  end
end

--[[
 * Refreshes the active tab
]]
function luapad.RefreshTabActive()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local aT = pS:GetActiveTab()
  if(not IsValid(aT)) then return end

  local tS = aT:GetStreamInfo()
  if(not tS) then return end

  local sD, sN = tS.Path, tS.Name
  local bB, sB, oB = luapad.GetPath(sD)

  if(bB) then
    local sCon = file.Read(sB .. sN, "DATA")
    if(sCon) then aT:SetContents(sCon)
      luapad.SetStatus("luapad.refresh.ok", "STAT_OK", oB, sN)
    else
      luapad.SetStatus("luapad.refresh.missing", "STAT_ER", oB, sN)
    end
  else
    luapad.SetStatus("luapad.refresh.readonly", "STAT_WR", oB, sN)
  end
end

--[[
 * Refreshes all tabs to the right
 * No tabs are found the index is empty
 * vTre > The tab to use as reference
 * bInc > Close also the reference tab
]]
function luapad.RefreshTabOther(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local iT = pS:GetTabIndex(vTre)
  if(not iT) then return end

  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  if(nI <= 0) then return end

  for iR = 1, nI do
    local cT = tI[iR].Tab
    if(iR ~= iT and IsValid(cT)) then
      local tS = cT:GetStreamInfo()
      local sD, sN = tS.Path , tS.Name
      local bB, sB, oB = luapad.GetPath(sD)
      if(bB) then
        local sF = (sB .. sN)
        local sCon = file.Read(sF, "DATA")
        if(sCon) then
          nU = nU + 1; cT:SetContents(sCon)
        else
          luapad.SetStatus("luapad.refresh.all_fail", "STAT_ER", oB, sN, nU, nI)
          return
        end
      end
    end
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.refresh.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.refresh.all_ok", "STAT_OK", nU, nI)
  end
end

function luapad.RefreshTabAll()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  if(nI <= 0) then return end

  for iR = 1, nI do
    local cT = tI[iR].Tab
    if(IsValid(cT)) then
      local tS = cT:GetStreamInfo()
      local sD, sN = tS.Path, tS.Name
      local bB, sB, oB = luapad.GetPath(sD)
      if(bB) then
        local sF = (sB .. sN)
        local sCon = file.Read(sF, "DATA")
        if(sCon) then
          nU = nU + 1; cT:SetContents(sCon)
        else
          luapad.SetStatus("luapad.refresh.all_fail", "STAT_ER", oB, sN, nU, nI)
          return
        end
      end
    end
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.refresh.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.refresh.all_ok", "STAT_OK", nU, nI)
  end
end

function luapad.GetRownum(sCon)
  local tDem = GLOB_CONFIG.DELIMS -- General delimiter reference
  local sCon = tostring(sCon or "") -- The contents to be extracted
  return select(2, sCon:gsub(tDem.R, tDem.L):gsub(tDem.L, ""))
end

--[[
 * Adds a tab to the property sheet files
 * name > The file name used used for streaming
 * cont > Text panel contents manipulated
 * path > The file path. Relative to the game folder
 * term > Tab custom title instead of the file name
 * icon > The icon being displayed on the tab node
 * teme > The theme being used for this specific tab
 * font > Font size ID to apply on the opened tab
 * tabs > Setup the opened file tab symbol size
 * tabi > Should the tab key insert actual tabs
 * wrap > Wrap the text to the next virtual line
 * gwid > Gutter width when not provided uses global
 * shpg > Show paragraph forced when adding the tab
 * hexm > Open the tab in hex view with the raw contents
]]
function luapad.AddTab(name, cont, path, term, icon, teme, font, tabs, tabi, wrap, gwid, shpg, hexm)
  if(SERVER) then return end

  local sNam = (luapad.IsHere(name) and tostring(name or "") or GLOB_CONFIG.FMNAME:format(0))
  local sCon = tostring(cont or "") -- The contents are not exported in the tab storage
  local sPth = (luapad.IsHere(path) and tostring(path or "") or table.concat(GLOB_CONFIG.DATADR))
  local sIco = (luapad.IsHere(icon) and tostring(icon) or "page_white")
  local sTag = (luapad.IsHere(term) and tostring(term) or nil)
  local sTem = (luapad.IsHere(teme) and tostring(teme) or VAR_THM:GetString())
  local iFon = math.floor(tonumber(font) or VAR_FSZ:GetFloat())
  local iTab = (tonumber(tabs) or VAR_TBS:GetInt())
  local bTab = (sCon:sub(1, 1) == "\t" or sCon:find("\n\t", 1, true) ~= nil)
  -- Saved tab settings win. Otherwise detect tabs or use the user settings
  local bTab = (bTab or VAR_TBI:GetBool()) -- Automatic global tabs detection
  if(luapad.IsHere(tabi)) then bTab = tobool(tabi) end -- Per-tab override
  local bWrp = VAR_WRP:GetBool() -- A saved "false" must not fall back to the user setting
  if(luapad.IsHere(wrap)) then bWrp = tobool(wrap) end -- Override the global config
  local iGuw = VAR_GTW:GetInt() -- Gutter width in case ,of global configuration
  if(luapad.IsHere(gwid)) then iGuw = tonumber(gwid) or iGuw end -- Default to convar
  iGuw = math.max(iGuw, 1 + string.len(tostring(luapad.GetRownum(sCon)))) -- Autofit
  local bSpg = VAR_SPR:GetBool() -- Show paragraph global configuration
  if(luapad.IsHere(shpg)) then bSpg = tobool(shpg) end

  local pSheet = luapad.PropertySheet
  if(not IsValid(pSheet)) then
    luapad.SetConsole("Failed creating an property sheet!", "STAT_ER")
    luapad.Frame:Remove(); return
  end

  local pText = vgui.Create("DLuapadEditor", pSheet)
  if(not IsValid(pText)) then
    luapad.SetConsole("Failed creating an editor panel!", "STAT_ER")
    luapad.Frame:Remove(); return
  end

  local nW, nH = pSheet:GetSize()
  pText:SetSize(nW, nH - 22)
  pText:Dock(FILL)
  pText:SetTabSize(iTab)
  pText:SetFontInfo(iFon)
  pText:SetTabInsert(bTab)
  pText:SetWordWrap(bWrp)
  pText:SetGutterWidth(iGuw)
  pText:SetShowParagraph(bSpg)
  pText[GLOB_CONFIG.STORKY] = {}

 --[[
   * Retrieves the storage info from the tab
  ]]
  function pText:GetStreamInfo()
    local tT = self:GetTable()
    return tT[GLOB_CONFIG.STORKY]
  end

  -- Configure stream info
  local tSor = pText:GetStreamInfo()
  tSor.Name = sNam -- The actual file name associated with the tab
  tSor.Path = sPth -- File path always relative to the game folder
  tSor.Term = sTag -- Tab term in case provided is displayed instead of name
  tSor.Icon = sIco -- Custom tab icon usually defined by the file extension
  tSor.Teme = sTem -- The theme being used for the tab text area
  tSor.Font = pText:GetFontInfo() -- The font being applied on the text area
  tSor.Tabs = pText:GetTabSize()  -- The tab size used when opening a file
  tSor.Tabi = pText:GetTabInsert() -- Whether the tab key inserts a real tab
  tSor.Wrap = pText:GetWordWrap() -- Whether long lines are wrapped
  tSor.Gwid = pText:GetGutterWidth() -- Line numbers gutter width
  tSor.Shpg = pText:GetShowParagraph() -- Individual show paragraph

  -- Configure the export values. Remove storage delimiter
  for sN, sS in pairs(tSor) do
    if(isstring(sS) and luapad.IsHere(sS)) then
      tSor[sN] = tSor[sN]:gsub(unpack(PATPATH_CONVERT.Save))
    end -- Make sure in the entries the delimiter is removed
  end

  -- A reference to the current
  local tInfo = pSheet:AddSheet(tostring(sTag or sNam), pText, luapad.ToIcon(sIco), false, false)
  local pTab  = tInfo.Tab; pTab:SetTooltip(sPth .. sNam)

  --[[
   * Retrieves the editor text area panel
  ]]
  function pTab:GetTextArea()
    return self:GetPanel()
  end

 --[[
   * Retrieves the storage info from the tab
   * An alias for the text area stream info
  ]]
  function pTab:GetStreamInfo()
    local pT = self:GetTextArea()
    if(not IsValid(pT)) then return nil end
    return pT:GetStreamInfo()
  end

  --[[
   * Retrieves the text from this tab
  ]]
  function pTab:GetContents()
    if(IsValid(self.HexView)) then return self.HexView:GetBytes() end
    local pT = self:GetTextArea()
    if(not IsValid(pT)) then return "" end
    return (pT:GetText() or "") -- Tabs are kept as real tabs
  end

  --[[
   * Retrieves the text from this tab
  ]]
  function pTab:SetContents(sC)
    if(IsValid(self.HexView)) then self.HexView:SetBytes(sC); return end
    local pT = self:GetTextArea()
    if(not IsValid(pT)) then return end
    pT:SetText(tostring(sC or "")) -- The editor renders tabs itself
    pT:RequestFocus()
    pT:SizeToContents()
  end

  --[[
   * Makes this tab the active one
  ]]
  function pTab:DoClick()
    self:GetPropertySheet():SetActiveTab(self)
  end

  --[[
   * Close the tab middle-clicked
  ]]
  function pTab:DoMiddleClick()
    local pS = self:GetPropertySheet()
    local tI = pS:GetItems()
    if(#tI == 1) then
      luapad.CloseTabAll()
    else
      pS:CloseTab(self, true)
    end
  end

  --[[
   * Open a new tab
  ]]
  function pTab:DoDoubleClick()
    local tS = self:GetStreamInfo()
    local bB, sB, oB = luapad.GetPath(tS.Path)
    if(bB) then
      luapad.NewTab(nil, oB)
    else
      luapad.NewTab()
    end
  end

  --[[
   * Show some tab options
  ]]
  function pTab:DoRightClick()
    local pMenu = DermaMenu()
    if(not IsValid(pMenu)) then return end
    pMenu:SetPos(gui.MousePos())

    -- Action menu with its sub-menus
    local pIn, pOp = pMenu:AddSubMenu("Action")
    pOp:SetIcon(luapad.ToIcon("lightning"))
    -- Action > File operations
    local sIn, sOp = pIn:AddSubMenu("File")
    sOp:SetIcon(luapad.ToIcon("table"))
    luapadAttachFileMenu(sIn, self)
    -- Action > Refresh a tab
    local sIn, sOp = pIn:AddSubMenu("Refresh")
    sOp:SetIcon(luapad.ToIcon("table_refresh"))
    luapadAttachRefreshMenu(sIn, self)
    -- Action > Execute a script
    local sIn, sOp = pIn:AddSubMenu("Execute")
    sOp:SetIcon(luapad.ToIcon("table_go"))
    luapadAttachExecuteMenu(sIn, self)
    -- Action > Close tabs
    local sIn, sOp = pIn:AddSubMenu("Close")
    sOp:SetIcon(luapad.ToIcon("table_delete"))
    luapadAttachCloseMenu(sIn, self)

    -- View menu with its sub-menus
    local pIn, pOp = pMenu:AddSubMenu("View")
    pOp:SetIcon(luapad.ToIcon("eye"))
    -- View > Change tab theme
    local sIn, sOp = pIn:AddSubMenu("Theme")
    sOp:SetIcon(luapad.ToIcon("folder_palette"))
    luapadAttachThemeMenu(sIn, self)
    -- View > Change tab font
    local sIn, sOp = pIn:AddSubMenu("Font")
    sOp:SetIcon(luapad.ToIcon("style"))
    luapadAttachFontMenu(sIn, self)
    -- View > Hex view inside the tab or in the side panel
    local pO = pIn:AddOption("Hex view", function() luapad.SetHexMode(self) end)
    pO:SetImage(luapad.ToIcon(IsValid(self.HexView) and "application_xp_terminal" or "application_view_detail"))
    pO:SetTooltip("Hold Shift to load the raw bytes from disk")
    pO = pIn:AddOption("Hex panel", function() luapad.OpenHex(self) end)
    pO:SetImage(luapad.ToIcon("application_side_expand"))
    pO:SetTooltip("Hold Shift to load the raw bytes from disk")

    -- Settings changes per tab
    local pIn, pOp = pMenu:AddSubMenu("Settings")
    pOp:SetIcon(luapad.ToIcon("cog"))
    luapadAttachSettingMenu(pIn, self)

    -- Copy tab internals
    local pIn, pOp = pMenu:AddSubMenu("Copy")
    pOp:SetIcon(luapad.ToIcon("table_multiple"))
    luapadAttachCopyMenu(pIn, self)

    -- Open menu
    pMenu:Open()
  end

  pTab:SetContents(sCon)
  pSheet:SetActiveTab(pTab)
  pSheet:InvalidateLayout()

  luapad.SetThemeEntry(pTab, sTem)

  -- Restore hex view using the raw contents, not the editor round trip
  if(tobool(hexm)) then luapad.SetHexMode(pTab, true, sCon) end

  return pTab
end

local function luapadSetCheckBox(pForm, vaRef, fAct)
  if(not IsValid(pForm)) then return end
  local sN = vaRef:GetName()
  local sP = pForm:GetStreamInfo()
  local sA = GLOB_CONFIG.ADDONN[2].."_+"
  local sK = sP:format(string.gsub(sN, sA, ""))
  local sT = (language.GetPhrase(sK) or sK)
  pForm:SetStreamInfo("DCheckBoxLabel", sK)
  local pI = vgui.Create("DCheckBoxLabel", pForm)
  if(not IsValid(pI)) then pForm:Close(); return end
  pI:SetText(sT)
  pI:SetDark(true)
  pI:Dock(TOP)
  pI:SetTall(30)
  if(vaRef:IsFlagSet(FCVAR_REPLICATED)) then
    pI:SetValue(vaRef:GetBool()) -- Client cannot change it
  else
    pI:SetConVar(sN)
  end
  pI:SetTooltip(vaRef:GetHelpText())
  if(isfunction(fAct)) then
    function pI:OnChange(vV) fAct(vV) end
  end
  return pI
end

local function luapadSetTextEntry(pForm, vaRef, fAct)
  if(not IsValid(pForm)) then return end
  local sN = vaRef:GetName()
  local sP = pForm:GetStreamInfo()
  local sA = GLOB_CONFIG.ADDONN[2].."_+"
  local sK = sP:format(string.gsub(sN, sA, ""))
  local sT = (language.GetPhrase(sK) or sK)
  pForm:SetStreamInfo("DTextEntry", sK)
  local nG, wL = 5, 180
  local pI = vgui.Create("DPanel", pForm)
  if(not IsValid(pI)) then pForm:Close(); return end
  pI:SetPaintBackground(false)
  pI:Dock(TOP)
  pI:SetTall(30)
  -- Create label
  local pL = vgui.Create("DLabel", pI)
  if(not IsValid(pL)) then pForm:Close(); return end
  pL:SetText(sT)
  pL:SetDark(true)
  pL:SetTooltip(vaRef:GetHelpText())
  -- Create text entry
  local pE = vgui.Create("DTextEntry", pI)
  if(not IsValid(pE)) then pForm:Close(); return end
  if(vaRef:IsFlagSet(FCVAR_REPLICATED)) then
    pE:SetValue(vaRef:GetString()) -- Client cannot change it
  else
    pE:SetConVar(vaRef:GetName())
  end
  pE:SetTooltip(vaRef:GetHelpText())
  -- Adjust the text entry width
  pI.PerformLayout = function(self, nW, nH)
    pL:SetPos(0, 0)
    pL:SetSize(wL, nH)
    pE:SetPos(wL + nG, 0)
    pE:SetSize((nW - wL - nG), nH)
  end
  if(isfunction(fAct)) then
    function pE:OnEnter() fAct(self:GetText()) end
  end
  return pE, pL, pI
end

local function luapadSetNumSlider(pForm, vaRef, nDec, fAct)
  if(not IsValid(pForm)) then return end
  local sN = vaRef:GetName()
  local sP = pForm:GetStreamInfo()
  local sA = GLOB_CONFIG.ADDONN[2].."_+"
  local sK = sP:format(string.gsub(sN, sA, ""))
  local sT = (language.GetPhrase(sK) or sK)
  pForm:SetStreamInfo("DNumSlider", sK)
  local pS = vgui.Create("DNumSlider", pForm)
  if(not IsValid(pS)) then pForm:Close(); return end
  pS:Dock(TOP)
  pS:SetTall(30)
  pS:SetText(sT)
  pS:SetDark(true)
  pS:SetMinMax(vaRef:GetMin() or 0, vaRef:GetMax() or 1)
  if(nDec ~= nil) then pS:SetDecimals(nDec) end
  if(vaRef:IsFlagSet(FCVAR_REPLICATED)) then
    pS:SetValue(vaRef:GetFloat()) -- Client cannot change it
  else
    pS:SetConVar(vaRef:GetName())
  end
  pS:SetTooltip(vaRef:GetHelpText())
  pS.Label:SetTooltip(vaRef:GetHelpText())
  if(isfunction(fAct)) then
    function pS:OnValueChanged(vV) fAct(vV) end
  end; return pS
end

local function luapadSetButton(pForm, sKey, fAcL, fAcR)
  if(not IsValid(pForm)) then return end
  local sP = pForm:GetStreamInfo()
  local sK = sP:format(sKey)
  local sT = (language.GetPhrase(sK) or sK)
  pForm:SetStreamInfo("DButton", sK)
  local pB = vgui.Create("DButton", pForm)
  if(not IsValid(pB)) then pForm:Close(); return end
  pB:Dock(TOP)
  pB:SetTall(30)
  pB:SetText(sT)
  if(isfunction(fAcL)) then
    function pB:DoClick() fAcL() end
  end
  if(isfunction(fAcR)) then
    function pB:DoRightClick() fAcR() end
  end
  return pB
end

--[[
 * Opens a frame panel to manipulate the user settings
 * If the panel is opened the main frame is considered visible
 * If an item fails to create the panel closing will report it
]]
function luapad.OpenSettingsUser()
  if(SERVER) then return end
  if(IsValid(luapad.Frame)) then
    luapad.Frame:CloseSettings()
  end
  luapad.UserSetting = vgui.Create("DFrame")
  local pFrame = luapad.UserSetting
  if(not IsValid(pFrame)) then
    local sE = language.GetPhrase("luapad.settings.error.no_frame")
    luapad.SetConsole(sE:format("user"), "STAT_ER"); return
  end
  -- Custom frame configuration
  local pItem = nil
  local nX, nY = gui.MousePos()
  local nW, nH = 400, 400
  local sW, sH = ScrW(), ScrH()
  -- Custom frame class methods
  pFrame[GLOB_CONFIG.STORKY] = {}
  function pFrame:SetStreamInfo(...)
    local tT = self:GetTable()
    tT[GLOB_CONFIG.STORKY] = {}
    tT[GLOB_CONFIG.STORKY].P = "luapad.settings.user.%s"
    tT[GLOB_CONFIG.STORKY].A = {...} -- Current info
  end
  function pFrame:GetStreamInfo()
    local tT = self:GetTable()
    local tS = tT[GLOB_CONFIG.STORKY]
    return tS.P, tS.A
  end
  function pFrame:OnClose()
    if(IsValid(self)) then
      local sP, tA = self:GetStreamInfo()
      if(sP and not table.IsEmpty(tA)) then local sC, sI = unpack(tA)
        luapad.SetStatus(sP:format("no_item"), "STAT_ER", "user", sC, sI)
      end
    end
    self:Remove(); luapad.UserSetting = nil
  end
  pFrame:SetTitle(language.GetPhrase("luapad.settings.user.title"):format(GLOB_CONFIG.ADDONN[1]))
  pFrame:SetStreamInfo()
  pFrame:SetSize(nW, nH)
  pFrame:SetIcon(luapad.ToIcon("user"))
  pFrame:DockPadding(10,30,10,10)
  pFrame:SetPos(math.Clamp(nX, 0, sW - nW), math.Clamp(nY, 0, sH - nH))
  pFrame:SetDeleteOnClose(true)
  -- Stream info mapping with UI panels
  local tKeys = {Vars = {}, Info = {"Gwid", "Tabi", "Tabs", "Shpg", "Wrap", "Font", "Teme"}}
  -- The range comes from the convar itself, so the numbers are not duplicated
  pItem = luapadSetCheckBox(pFrame, VAR_TBI)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_TBI] = pItem
  pItem = luapadSetCheckBox(pFrame, VAR_SPR)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_SPR] = pItem
  pItem = luapadSetCheckBox(pFrame, VAR_WRP)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_WRP] = pItem
  pItem = luapadSetTextEntry(pFrame, VAR_THM)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_THM] = pItem
  pItem = luapadSetNumSlider(pFrame, VAR_TBS, 0)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_TBS] = pItem
  pItem = luapadSetNumSlider(pFrame, VAR_GTW, 0)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_GTW] = pItem
  pItem = luapadSetNumSlider(pFrame, VAR_FSZ, 0)
  if(not IsValid(pItem)) then return end
  tKeys.Vars[VAR_FSZ] = pItem
  pItem = luapadSetNumSlider(pFrame, VAR_MXF, 0)
  if(not IsValid(pItem)) then return end
  pItem = luapadSetNumSlider(pFrame, VAR_STM, 2)
  if(not IsValid(pItem)) then return end
  -- Update the settings panel from a source table
  local function updatePanelSettings(tS)
    if(not istable(tS)) then return end
    local tC = GLOB_CONFIG.VARUSR

    for iD = 1, #tC do
      local vO, vM = tC[iD][1], tC[iD][2]
      local pI = tKeys.Vars[vO]

      if(IsValid(pI)) then
        local vV = tS[tKeys.Info[iD]]

        if(vV == nil) then
          vV = vO[vM](vO)
        end

        pI:SetValue(vV)
      end
    end
  end
  -- Apply the current configuration setting on one tab
  local function applySingleUnit(vTre)
    local tC = GLOB_CONFIG.VARUSR
    local pS = luapad.PropertySheet; if(not IsValid(pS)) then
      luapad.SetConsole("Sheet panel invalid!", "STAT_ER"); return false end
    local pT = pS:GetTabSwitch(vTre); if(not IsValid(pT)) then
      luapad.SetConsole("Active tab invalid!", "STAT_ER"); return false end
    local pA = pT:GetTextArea(); if(not IsValid(pA)) then
      luapad.SetConsole("Text area invalid!", "STAT_ER"); return false end
    for iD = 1, #tC do local tV = tC[iD]
      local vO, vM, vF = tV[1], tV[2], tV[3]
      if(isstring(vM) and isfunction(vF)) then
        local bS, oR = pcall(vO[vM], vO); if(not bS) then
          luapad.SetConsole("Convar [%s] method [%s] error: %s!", "STAT_ER", iD, vM, oR); return false end
        local bS, oR = pcall(vF, pT, pA, oR); if(not bS) then
          luapad.SetConsole("Action [%s] update [%s] error: %s!", "STAT_ER", iD, vM, oR); return false end
      end
    end; return true
  end
  -- Apply the current configuration setting on all tabs
  pItem = luapadSetButton(pFrame, "manager", applySingleUnit,
    function() -- Apply on all tabs just loops on the property sheet
      local pS = luapad.PropertySheet; if(not IsValid(pS)) then
        luapad.SetConsole("Sheet panel invalid!", "STAT_WR"); return end
      local tI = pS:GetItems() -- Loop trough all the tabs and call
      for iD = 1, #tI do if(not applySingleUnit(tI[iD].Tab)) then return end end
    end)
  if(not IsValid(pItem)) then return end
  -- Update the panel from the active tab or current convars
  pItem = luapadSetButton(pFrame, "syncmenu",
    function() -- Left click: active tab settings
      local pS = luapad.PropertySheet
      if(not IsValid(pS)) then return end
      local pT = pS:GetTabSwitch()
      if(not IsValid(pT)) then return end
      local tS = pT:GetStreamInfo()
      if(not istable(tS)) then return end
      updatePanelSettings(tS)
    end,
    function() -- Right click: current convar settings
      local tS = {}
      local tC = GLOB_CONFIG.VARUSR
      for iD = 1, #tC do
        local vO, vM = tC[iD][1], tC[iD][2]
        tS[tKeys.Info[iD]] = vO[vM](vO)
      end
      updatePanelSettings(tS)
    end
  )
  if(not IsValid(pItem)) then return end
  -- Reset all the values to the defaults
  pItem = luapadSetButton(pFrame, "revert",
    function() local tC = GLOB_CONFIG.VARUSR
      for iD = 1, #tC do local tV = tC[iD]; tV[1]:Revert() end
    end)
  if(not IsValid(pItem)) then return end
  pFrame:InvalidateLayout(true)
  pFrame:InvalidateChildren(true)
  local iX, iY = pItem:GetPos()
  local iW, iH = pItem:GetSize()
  local nL, nT, nR, nB = pFrame:GetDockPadding()
  pFrame:SetSize(nW, iY + iH + nB)
  pFrame:SetStreamInfo()
  pFrame:MakePopup()
end

--[[
 * Sends admin setting values to the server
 * tV > Array of {convar, value} pairs
]]
local function luapadSendAdmin(tV)
  if(SERVER) then return end
  if(not istable(tV)) then return end
  local tC, nV = GLOB_CONFIG.ADDONN, #tV
  net.Start(tC[2]..".AdminSetting")
  net.WriteUInt(nV, 8)
  for iD = 1, nV do
    local vV = tV[iD]
    net.WriteString(vV[1]:GetName())
    net.WriteString(tostring(vV[2]))
  end
  net.SendToServer()
end

--[[
 * Opens a frame panel to manipulate the user settings
 * If the panel is opened the main frame is considered visible
 * If an item fails to create the panel closing will report it
]]
function luapad.OpenSettingsAdmin()
  if(SERVER) then return end
  local user = LocalPlayer()
  if(not canUserAccess(user, true, true)) then
    luapad.SetStatus("luapad.settings.denied", "STAT_WR"); return end
  if(IsValid(luapad.Frame)) then
    luapad.Frame:CloseSettings()
  end
  luapad.AdminSetting = vgui.Create("DFrame")
  local pFrame = luapad.AdminSetting
  if(not IsValid(pFrame)) then
    local sE = language.GetPhrase("luapad.settings.error.no_frame")
    luapad.SetConsole(sE:format("admin"), "STAT_ER"); return
  end
  -- Custom frame configuration
  local pItem, tVar = nil, {}
  local nX, nY = gui.MousePos()
  local nW, nH = 400, 400
  local sW, sH = ScrW(), ScrH()
  -- Custom frame class methods
  pFrame[GLOB_CONFIG.STORKY] = {}
  function pFrame:SetStreamInfo(...)
    local tT = self:GetTable()
    tT[GLOB_CONFIG.STORKY] = {}
    tT[GLOB_CONFIG.STORKY].P = "luapad.settings.admin.%s"
    tT[GLOB_CONFIG.STORKY].A = {...} -- Current info
  end
  function pFrame:GetStreamInfo()
    local tT = self:GetTable()
    local tS = tT[GLOB_CONFIG.STORKY]
    return tS.P, tS.A
  end
  function pFrame:OnClose()
    if(IsValid(self)) then
      local sP, tA = self:GetStreamInfo()
      if(sP and not table.IsEmpty(tA)) then local sC, sI = unpack(tA)
        luapad.SetStatus(sP:format("no_item"), "STAT_ER", "admin", sC, sI)
      end
    end
    self:Remove(); luapad.AdminSetting = nil
  end
  pFrame:SetTitle(language.GetPhrase("luapad.settings.admin.title"):format(GLOB_CONFIG.ADDONN[1]))
  pFrame:SetStreamInfo()
  pFrame:SetSize(nW, nH)
  pFrame:SetIcon(luapad.ToIcon("user_suit"))
  pFrame:DockPadding(10,30,10,10)
  pFrame:SetPos(math.Clamp(nX, 0, sW - nW), math.Clamp(nY, 0, sH - nH))
  pFrame:SetDeleteOnClose(true)
  -- The controls hold pending values until they are sent to the server
  pItem = luapadSetCheckBox(pFrame, VAR_ADM)
  if(not IsValid(pItem)) then pFrame:Close() return end
  table.insert(tVar, {pItem, VAR_ADM, "GetChecked"})
  pItem = luapadSetCheckBox(pFrame, VAR_EDT)
  if(not IsValid(pItem)) then pFrame:Close() return end
  table.insert(tVar, {pItem, VAR_EDT, "GetChecked"})
  pItem = luapadSetCheckBox(pFrame, VAR_GAM)
  if(not IsValid(pItem)) then pFrame:Close() return end
  table.insert(tVar, {pItem, VAR_GAM, "GetChecked"})
  pItem = luapadSetNumSlider(pFrame, VAR_CHR, 0)
  if(not IsValid(pItem)) then pFrame:Close() return end
  table.insert(tVar, {pItem, VAR_CHR, "GetValue"})
  pItem = luapadSetNumSlider(pFrame, VAR_ARN, 0)
  if(not IsValid(pItem)) then pFrame:Close() return end
  table.insert(tVar, {pItem, VAR_ARN, "GetValue"})
  -- Reads the control values or the convar defaults
  local function collectValues(bDef)
    local tV = {}
    for iD = 1, #tVar do local tI = tVar[iD]
      local pI, vC, sM = tI[1], tI[2], tI[3]
      local vV = (bDef and vC:GetDefault() or pI[sM](pI))
      if(isbool(vV)) then vV = (vV and 1 or 0) -- Boolean
      elseif(isnumber(vV)) then vV = math.Round(vV, pI:GetDecimals())
      else vV = tostring(vV or "") end -- Default to string
      tV[iD] = {vC, vV} -- String does not need conversion
    end; return tV
  end
  -- Updates the controls with the provided or replicated values
  local function updateControls(tV)
    for iD = 1, #tVar do local tI = tVar[iD]
      local pI, vC, sM = tI[1], tI[2], tI[3]
      local vV = (tV and tV[iD][2] or vC:GetString())
      if(sM == "GetChecked") then
        pI:SetValue(tobool(vV))
      elseif(sM == "GetText") then
        pI:SetValue(tostring(vV))
      else
        pI:SetValue(tonumber(vV) or 0)
      end
    end
  end
  -- Send the pending values to the server or reload the replicated ones
  pItem = luapadSetButton(pFrame, "manager",
    function() local tV = collectValues(false); luapadSendAdmin(tV) end,
    function() updateControls() end)
  if(not IsValid(pItem)) then pFrame:Close() return end
  -- Reset all the values to the defaults on the server
  pItem = luapadSetButton(pFrame, "revert",
    function() local tV = collectValues(true)
      updateControls(tV); luapadSendAdmin(tV)
    end)
  if(not IsValid(pItem)) then pFrame:Close() return end
  pFrame:InvalidateLayout(true)
  pFrame:InvalidateChildren(true)
  local iX, iY = pItem:GetPos()
  local iW, iH = pItem:GetSize()
  local nL, nT, nR, nB = pFrame:GetDockPadding()
  pFrame:SetSize(nW, iY + iH + nB)
  pFrame:SetStreamInfo()
  pFrame:MakePopup()
end

function luapad.OpenExecuteMenu()
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  luapadAttachExecuteMenu(pMenu)
  pMenu:Open()
end

function luapad.OpenRefreshMenu()
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  luapadAttachRefreshMenu(pMenu)
  pMenu:Open()
end

function luapad.OpenCloseMenu()
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  luapadAttachCloseMenu(pMenu)
  pMenu:Open()
end

function luapad.SetFontEntry(vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  pT:GetTextArea():SetFontInfo()
end

function luapad.OpenFontMenu(vTre)
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  luapadAttachFontMenu(pMenu, vTre)
  pMenu:Open()
end

--[[
 * Apply a theme on a tab via the console variable
 * vTre > Tab index to update the theme for
 * sTem > Theme source to use. Defaults to convar
]]
function luapad.SetThemeEntry(vTre, sTem)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local sV = tostring(sTem or VAR_THM:GetString())
  local tT = GLOB_CONFIG.TEMSRC
  local bI, sI, sT = luapad.DecodeTheme(sV)
  local sD = luapad.EncodeTheme(bI, sI, sT)
  if(sI == tT.S) then
    local tS = derma.GetNamedSkin(sT)
    if(istable(tS)) then
      luapad.SetThemeSkin(pT, tS, sT)
    else
      pA:SetThemeDefault()
      luapad.SetStatus("luapad.theme.skin_na", "STAT_WR", sT)
    end
  elseif(sI == tT.F) then
    luapad.SetThemeFile(pT, sT)
  else
    local bD = (sT:sub(1, 1) == "V")
    local bB = (sT:sub(2, 2) == "V")
    pT:GetTextArea():SetThemeDefault(bD, bB)
  end
  -- Apply theme inversion
  if(bI) then pA:SetThemeInvert() end
  -- Save theme in the stream info
  pT:GetStreamInfo().Teme = sD
end

--[[
 * Opens the theme selection context menu
]]
function luapad.OpenThemeMenu(vTre)
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  luapadAttachThemeMenu(pMenu, vTre)
  pMenu:Open()
end

--[[
 * Saves the current tab theme to a file
 * vTre > The tab to save the theme for (def active)
 * sN   > A custom name for our theme
 * bOvr > Force overwrite flag
]]
function luapad.SaveThemeFile(vTre, sN, bOvr)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local tD = GLOB_CONFIG.THMDEF
  local tV = GLOB_CONFIG.VALDFS
  local sN = tostring(sN or tD[2])
  if(not luapad.IsHere(sN)) then
    luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
    return
  end
  if(not luapad.IsPath(sN)) then
    luapad.SetStatus("luapad.name.reserved", "STAT_ER", sN)
    return
  end
  if(sN:match(tV[1])) then
    luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
    return
  end
  local oB, sB, sF = GLOB_CONFIG.DATADR[1]..tD[1], tD[1], sN..".txt"
  -- If the theme directory is missing, create it
  if(not file.IsDir(sB, "DATA")) then file.CreateDir(sB) end
  -- If the file already exists prompt to replace while validating user input
  if(bOvr or not file.Exists(sB..sF, "DATA")) then
    -- Open the file so the theme can be extracted
    local fO = file.Open(sB..sF, "wb", "DATA")
    if(not fO) then -- The file open attempt has failed
      luapad.SetStatus("luapad.theme.open_fail", "STAT_WR", oB, sF)
      return -- Exit the routine end report the status
    end
    local tK = pA:GetThemeKeys()
    local tO = {1, 2, 3, 4, 5, 6}
    local sEx = GLOB_CONFIG.DELIMS.I
    local tH = pA:GetTable().Highlight
    for iK = 1, #tK do -- Highlight keys
      local sK = tK[iK] -- Process a key
      if(tH[sK]) then tO[1] = sK -- Exists
        local vC, bB = tH[sK][1], tH[sK][2]
        tO[2], tO[3], tO[4], tO[5] = vC:Unpack()
        tO[6] = (bB and "V" or "X") -- Bold
        fO:Write(table.concat(tO, sEx)); fO:Write("\n")
      end
    end; fO:Flush(); fO:Close()
    luapad.SetStatus("luapad.theme.save_ok", "STAT_OK", oB, sF)
  else
    luapad.ShowConfirmDialog(
      "The theme already exists. Keep the same name to replace or choose a different name.",
      sN, -- Fill the textbox with the current name
      function(sName)
        -- Same name: replace confirmed
        local sU = string.StripExtension(tostring(sName or ""))
        -- Different name: validate it and ask again if it also exists
        luapad.SaveThemeFile(pT, sU, (sU == sN))
      end, nil, "Save", "Cancel"
    )
  end
end

--[[
 * Apply a theme on a tab via a theme file
 * vTre > Theme index/object to apply for
 * sN   > Theme file to apply (no extension)
]]
function luapad.SetThemeFile(vTre, sN)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local tD = GLOB_CONFIG.THMDEF
  local tV = GLOB_CONFIG.VALDFS
  local sN = tostring(sN or tD[2])
  if(not luapad.IsHere(sN)) then
    luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
    return
  end
  if(sN:match(tV[1])) then
    luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
    return
  end
  local oB, sB, sF = GLOB_CONFIG.DATADR[1]..tD[1], tD[1], sN..".txt"
  if(not file.IsDir(sB, "DATA")) then file.CreateDir(sB) end
  -- Open the file so the theme can be extracted
  local sR = file.Read(sB..sF, "DATA")
  if(not sR) then
    luapad.SetStatus("luapad.theme.file_miss", "STAT_WR", oB, sF)
    return -- Exit the routine end report the status
  end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local sEx = GLOB_CONFIG.DELIMS.I
  local sRw = GLOB_CONFIG.DELIMS.N
  local tW = sRw:Explode(sR, true)
  local tH = pA:GetTable().Highlight
  for iD = 1, #tW do -- Every line contains token and color
    local tT = sEx:Explode(tW[iD]) -- Empty lines
    for iT = 1, 6 do tT[iT] = tostring(tT[iT] or ""):Trim() end
    local sT = tT[1] -- Color token to search for
    if(tH[sT]) then -- Color token is present so update
      local nR = luapad.ToColor(tT[2], 0)
      local nG = luapad.ToColor(tT[3], 0)
      local nB = luapad.ToColor(tT[4], 0)
      local nA = luapad.ToColor(tT[5], 255)
      tH[sT][1] = Color(nR, nG, nB, nA)
      tH[sT][2] = (tT[6]:sub(1, 1) == "V")
    end
  end
  pA:RefreshView()
  pA:InvalidateLayout()
end

--[[
 * Apply a theme on a tab via a derma skin
]]
function luapad.SetThemeSkin(vTre, tS, sS)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local tS = (tS or derma.GetDefaultSkin())
  if(not istable(tS)) then return end
  local tH = pA:GetTable().Highlight
  local sD = GLOB_CONFIG.DELIMS.V
  local tK, tM = pA:GetThemeKeys()
  for iK = 1, #tK do
    local sK = tK[iK]
    local vM = tM[sK]
    if(vM and isstring(vM[1])) then
      local sP, bB = vM[1], tobool(tH[sK][2])
      local bO = (vM[2] ~= nil) and tobool(vM[2]) or bB
      local vP, tP = tS, sD:Explode(sP)
      for iP = 1, #tP do vP = vP[tP[iP]]
        if(not vP) then
          luapad.SetStatus("luapad.theme.skin_miss", "STAT_WR", sS, sP)
          return -- Somewhere along the way a color cannot be obtained
        end
      end
      if(not IsColor(vP)) then
        luapad.SetStatus("luapad.theme.skin_bad", "STAT_WR", sS, sP)
        return -- Somewhere along the way a color cannot be obtained
      end
      tH[sK][1], tH[sK][2] = vP, bO
    end -- Update the string expression
  end
  pA:RefreshView()
  pA:InvalidateLayout()
end

function luapad.IsOpen(name, path)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return false end

  local tI = pS:GetItems()
  local nI = #tI
  if(nI <= 0) then return false end

  local sPth = tostring(path or "")
  local sNam = tostring(name or "")

  if(sPth ~= "") then
    sNam = sPth .. sNam
  end

  for iD = 1, nI do
    local tP = tI[iD]
    local tS = tP.Tab:GetStreamInfo()
    local sF = tS.Path .. tS.Name
    local sN, sT = tS.Name, tS.Term
    if(sPth ~= "") then
      if(sF == sNam) then return true end
    else
      if(sN == sNam) then return true end
      if(sT == sNam) then return true end
    end
  end; return false
end

--[[
 * Adds a new tab to the property sheet files
 * New tabs must always be opened in the data folder
 * cont > Text panel contents manipulated
 * path > The file path relative to the game folder
]]
function luapad.NewTab(cont, path)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local bB, sB, oB = luapad.GetPath(path)

  if(bB) then
    local pA = pS:GetActiveTab()
    local nF = VAR_MXF:GetInt()
    local sF = GLOB_CONFIG.FMNAME
    local sO = sB .. sF
    local tI, iF = pS:GetItems(), nil
    local sCon = tostring(cont or "")

    file.CreateDir(sB)

    for iD = 1, nF do
      local sT, sN = sO:format(iD), sF:format(iD)
      if (not file.Exists(sT, "DATA") and not luapad.IsOpen(sN)) then
        iF = iD
        break
      end
    end

    if(iF) then -- Index is present open the file
      if(IsValid(pA)) then local tS = pA:GetStreamInfo()
        luapad.AddTab(sF:format(iF), sCon, oB, nil, nil, tS.Teme, tS.Font, tS.Tabs)
        luapad.SetStatus("luapad.newtab.active", "STAT_OK", oB)
      else
        luapad.AddTab(sF:format(iF), sCon, oB)
        luapad.SetStatus("luapad.newtab.default", "STAT_OK", oB)
      end
    else -- Rise a status bar message
      luapad.SetStatus("luapad.newtab.limit", "STAT_ER", nF, oB)
    end
  else
    luapad.SetStatus("luapad.newtab.denied", "STAT_WR", oB)
  end
end

--[[
 * Adds a new tab relative to the active tab path
]]
function luapad.NewTabActive()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local aT = pS:GetActiveTab()
  if(not IsValid(aT)) then return end

  luapad.NewTab(nil, aT:GetStreamInfo().Path)
end

--[[
 * Every request is relative to the main game folder
 * Paths starting with `data/` use the `data` folder
 * This is done so that the file can be reloaded properly
 * Otherwise it will just read the game file system where
 * the content is refreshed during the game startup
]]
function luapad.OpenTree()
  if(SERVER) then return end

  local pSheet = luapad.PropertySheet
  if(not IsValid(pSheet)) then return end

  if (luapad.BrowserArea) then
    local pB = luapad.BrowserArea
    if(IsValid(pB)) then pB:Remove() end
    luapad.BrowserArea = nil
  end

  local nR = GLOB_CONFIG.FRACGR
  local nX, nY = pSheet:GetPos()
  local nW, nH = pSheet:GetSize()
  local nM = (nR * nW) / 2
  -- Browser position and size
  local xB, yB = (nX + (nW - nM)), (nY + 22)
  local xS, yS = nM, (nH - 23)
  -- Base panel to dock others to
  luapad.BrowserArea = vgui.Create("DPanel", luapad.Frame)
  if(not IsValid(luapad.BrowserArea)) then return end
  luapad.BrowserArea:DockPadding(2,2,2,2)
  luapad.BrowserArea:SetPos(xB, yB)
  luapad.BrowserArea:SetSize(xS, yS)

  -- Close Button with the entire span
  local pClose = vgui.Create("DButton", luapad.BrowserArea)
  if(not IsValid(pClose)) then return end
  pClose:Dock(LEFT)
  pClose:SetWide(16)
  pClose:SetText("X")
  pClose:SetTooltip("Close")
  function pClose:DoClick()
    local pB = luapad.BrowserArea
    if(IsValid(pB)) then pB:Remove() end
    luapad.BrowserArea = nil
  end

  -- Tree panel to browse for a file
  local pTree = vgui.Create("DFileBrowser", luapad.BrowserArea)
  if(not IsValid(pTree)) then return end
  pTree:Clear()
  pTree:Dock(FILL)
  pTree:SetTooltip("File selection browser")
  luapad.BrowserArea:InvalidateChildren(true)
  -- Populate an origin relative to the game folder
  function pTree:PopulateOrigin(sD)
    -- Check of the leading folder is enabled
    local bB, sB, oB = luapad.GetPath(sD)
    local sN = oB:gsub("/.*$", "")
    local tC = ENABLE_FOLDER[sN]
    if(not tC) then pClose:DoClick()
      luapad.SetStatus("luapad.browse.banned", "STAT_WR", oB)
      return
    end
    local tK = table.GetKeys(ENABLE_EXTENS)
    local sE = "*."..table.concat(tK, " *.")
    self:SetTooltip("Folder structure: " .. oB)
    self:SetPath(bB and "DATA" or "GAME")
    self:SetBaseFolder((bB and sB or oB):sub(1, -2))
    self:SetFileTypes(sE)
    self:SetOpen(true)
  end
  -- Open the file when double clicked
  function pTree:OnDoubleClick(sF, pP)
    local sN = string.GetFileFromFilename(sF)
    local sD = string.GetPathFromFilename(sF)
    local sE = string.GetExtensionFromFilename(sF)
    local tE = (sE and ENABLE_EXTENS[sE] or nil)
    local sI = (tE and tE.Icon or "page")
    local bP, sT = (self:GetPath() == "DATA"), VAR_THM:GetString()
    local bB, sB, oB = luapad.GetPath(bP and GLOB_CONFIG.DATADR[1]..sD or sD)
    if(luapad.IsOpen(sN, oB)) then
      luapad.SetStatus("luapad.browse.opened", "STAT_WR", oB, sN)
      return
    end
    if(bB) then -- The contents in the data folder are refreshed on write
      luapad.AddTab(sN, file.Read(sB .. sN, "DATA"), oB, nil, sI, sT)
    else -- Every other folder could not be refreshed but read
      luapad.AddTab(sN, file.Read(oB .. sN, "GAME"), oB, nil, sI, sT)
    end
  end
  -- Called after a file is clicked
  function pTree:OnSelect(sF, pF)
  end
  -- Copy the full path after right click
  function pTree:OnRightClick(sF, pF)
    SetClipboardText(sF)
  end
  return pTree
end


--[[
 * Every request is relative to the main game folder
 * Paths starting with `data/` use the `data` folder
 * This is done so that the file can be reloaded properly
 * Otherwise it will just read the game file system where
 * the content is refreshed during the game startup
]]
function luapad.OpenSearch(sCon)
  if(SERVER) then return end

  local pSheet = luapad.PropertySheet
  if(not IsValid(pSheet)) then return end

  if (luapad.SearchArea) then
    local pB = luapad.SearchArea
    if(IsValid(pB)) then pB:Remove() end
    luapad.SearchArea = nil
  end

  local nR = GLOB_CONFIG.FRACGR
  local nC, nB, nP = 16, 25, 2
  local nK = nC -- Size of the plain search checkbox
  local nX, nY = pSheet:GetPos()
  local nW, nH = pSheet:GetSize()
  local nM = (nR * nW) / 2
  -- Browser position and size
  local xB, yB = (nX + (nW - nM)), (nY + nB)
  local xS, yS = nM, (nB + nC + 4 * nP)
  -- Base panel to dock others to
  luapad.SearchArea = vgui.Create("DPanel", luapad.Frame)
  if(not IsValid(luapad.SearchArea)) then return end
  luapad.SearchArea:DockPadding(nP,nP,nP,nP)
  luapad.SearchArea:SetPos(xB, yB)
  luapad.SearchArea:SetSize(xS, yS)
  luapad.SearchArea:InvalidateLayout()

  -- Close Button with the entire span
  local pClose = vgui.Create("DButton", luapad.SearchArea)
  if(not IsValid(pClose)) then return end
  pClose:Dock(BOTTOM)
  pClose:SetTall(nC)
  pClose:SetText("X")
  pClose:SetTooltip("Close")
  function pClose:DoClick()
    local pB = luapad.SearchArea
    if(IsValid(pB)) then pB:Remove() end
    luapad.SearchArea = nil
  end

  local pText = vgui.Create("DTextEntry", luapad.SearchArea)
  if(not IsValid(pText)) then return end
  local xT, yT = 2, 2
  -- The text entry gives up some width for the checkbox and its two gaps
  local uT, vT = (xS - 8 * nP - 2 * nB - nK), nB
  pText:SetPos(xT, yT)
  pText:SetSize(uT, vT)
  pText:SetText(tostring(sCon or ""))
  pText:SetTooltip(language.GetPhrase("luapad.search.text"))

  -- Button to search backwards
  local pPrev = vgui.Create("DButton", luapad.SearchArea)
  if(not IsValid(pPrev)) then return end
  local xL = (xT + pText:GetWide() + 2 * nP)
  pPrev:SetText("<")
  pPrev:SetTooltip(language.GetPhrase("luapad.search.prev"))
  pPrev:SetPos(xL, yT)
  pPrev:SetSize(nB, nB)

  -- Checkbox between the buttons. When checked, the search is plain (no patterns)
  local pPlain = vgui.Create("DCheckBox", luapad.SearchArea)
  if(not IsValid(pPlain)) then return end
  local xK = (xL + pPrev:GetWide() + 2 * nP)
  local yK = (yT + math.floor((nB - nK) / 2)) -- Center vertically against the buttons
  pPlain:SetPos(xK, yK)
  pPlain:SetSize(nK, nK)
  pPlain:SetValue(false)
  pPlain:SetTooltip("Plain search (no patterns) when checked")

  -- Button to search forward
  local pNext = vgui.Create("DButton", luapad.SearchArea)
  if(not IsValid(pNext)) then return end
  local xR = (xK + pPlain:GetWide() + 2 * nP)
  pNext:SetText(">")
  pNext:SetTooltip(language.GetPhrase("luapad.search.next"))
  pNext:SetPos(xR, yT)
  pNext:SetSize(nB, nB)

  -- Searches the active text area forward or backwards (bRev)
  local function nextSearch(bRev)
    local pS = luapad.PropertySheet
    if(not IsValid(pS)) then return end
    local pA = pS:GetActiveTab()
    if(not IsValid(pA)) then return end
    local pT = pA:GetTextArea()
    if(not IsValid(pT)) then return end
    local sC = pText:GetText()
    if(not luapad.IsHere(sC)) then return end
    local bP = pPlain:GetChecked() -- Plain search flag
    local tT = pT:GetTable()
    local tS = pT:CopyPosition(tT.Start)
    local tC = pT:CopyPosition(tT.Caret)
    local tR, cR, cP = tT.Rows, tC[1], tC[2]
    local mR, mS, mE -- Match row, start and end. Stays nil when nothing is found

    if(bRev) then
      local sR, sP = tS[1], tS[2]
      -- Search limit is the beginning of the selection (whichever of Start/Caret comes first)
      if(sR < cR or (sR == cR and sP < cP)) then cR, cP = sR, sP end
      for iR = cR, 1, -1 do
        local sL = tR[iR]
        local nL = #sL
        -- On the caret row the match must end before the limit, on the rest of the rows anywhere
        local nLim = (iR == cR) and cP or (nL + 1)
        local lS, lE, iI = nil, nil, 1
        while(iI <= nL) do -- Walk all the matches in the row and remember the last valid one
          local iS, iE = string.find(sL, sC, iI, bP)
          if(not iS or iS >= nLim) then break end
          if(iE < nLim) then lS, lE = iS, iE end
          iI = iS + 1 -- Advance by one so overlapping matches are not skipped
        end
        if(lS and lE) then
          mR, mS, mE = iR, lS, lE
          break -- Drop the loop
        end
      end
    else
      for iR = cR, pT:GetRownum() do
        local iS, iE = string.find(tR[iR], sC, cP, bP)
        if(iS and iE) then
          mR, mS, mE = iR, iS, iE
          break -- Drop the loop
        end; cP = 1 -- Start at the beginning on the next row
      end
    end

    if(mR) then -- The thing is found so move the caret to mark it
      tS[1], tC[1], tS[2], tC[2] = mR, mR, mS, (mE + 1); pT:SetCaret(tC, tS)
      luapad.SetStatus("luapad.search.found", "STAT_OK", sC, mR, mS, mE)
    elseif(bRev) then -- Nothing found backwards, so go to the end of the text
      local iL = pT:GetRownum()
      local nE = #tR[iL] + 1
      luapad.SetStatus("luapad.search.start", "STAT_OK", sC)
      tS[1], tC[1], tS[2], tC[2] = iL, iL, nE, nE; pT:SetCaret(tC, tS)
    else -- Nothing found forward, so go to the beginning of the text
      luapad.SetStatus("luapad.search.end", "STAT_OK", sC)
      tS[1], tC[1], tS[2], tC[2] = 1, 1, 1, 1; pT:SetCaret(tC, tS)
    end
  end

  function pPrev:DoClick() nextSearch(true) end
  function pNext:DoClick() nextSearch(false) end

  -- Create closures so the file text area can access the search
  function luapad.SearchArea:GetTextArea() return pText end
  function luapad.SearchArea:GetButtonNext() return pNext end
  function luapad.SearchArea:GetButtonPrev() return pPrev end
  function luapad.SearchArea:GetCheckPlain() return pPlain end
  function luapad.SearchArea:GetSearchClose() return pClose end

  return pText
end

--[[
 * Opens the file broswer with origin equl to:
 * 1. Path is given: Use it to override browser tree origin
 * 2. Path is empty: Use default or active tab for origin
]]
function luapad.OpenScript(path)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local tI = pS:GetItems()
  local bD = (input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT))

  if(path ~= nil) then
    local bB, sB, oB = luapad.GetPath(path)
    if(not canOperateIn(oB)) then
      luapad.SetStatus("luapad.browse.restrict", "STAT_WR", oB)
      return -- The passed
    end
    local pB = luapad.OpenTree()
    if(not IsValid(pB)) then
      luapad.SetStatus("luapad.browse.restrict", "STAT_ER", oB)
      return
    end
    pB:PopulateOrigin(oB)
    luapad.SetStatus("luapad.browse.provided", "STAT_OK", oB)
  elseif(bD or #tI == 0) then -- No active tab is present and path is empty
    local oB = table.concat(GLOB_CONFIG.DATADR)
    local pB = luapad.OpenTree()
    if(not IsValid(pB)) then
      luapad.SetStatus("luapad.browse.noitem", "STAT_ER", oB)
      return
    end
    pB:PopulateOrigin(oB)
    luapad.SetStatus("luapad.browse.default", "STAT_OK", oB)
  else -- If editor is not empty there will always be an active tab
    local aT = pS:GetActiveTab()
    if(not IsValid(aT)) then
      luapad.SetStatus("luapad.browse.noactb", "STAT_ER")
      return
    end
    local tS = aT:GetStreamInfo()
    if(not canOperateIn(tS.Path)) then
      luapad.SetStatus("luapad.browse.restrict", "STAT_WR", tS.Path)
      return
    end
    local pB = luapad.OpenTree()
    if(not IsValid(pB)) then
      luapad.SetStatus("luapad.browse.noitem", "STAT_ER", tS.Path)
      return
    end
    pB:PopulateOrigin(tS.Path)
    luapad.SetStatus("luapad.browse.active", "STAT_OK", tS.Path)
  end
end

function luapad.OpenBrowseMenu()
  if(SERVER) then return end

  local tK = table.GetKeys(ENABLE_FOLDER)
  table.sort(tK, function(u, v)
    local ru = ENABLE_FOLDER[u]
    local rv = ENABLE_FOLDER[v]
    return (ru.ID < rv.ID)
  end)
  local pMenu = DermaMenu()
  if(not IsValid(pMenu)) then return end
  pMenu:SetPos(gui.MousePos())
  local uI = "computer"
  for iD = 1, #tK do
    local sD = tK[iD]
    local sU = sD:gsub("^%l", string.upper)
    local sI = (ENABLE_FOLDER[sD].Icon or uI)
    pMenu:AddOption(sU, function()
      local bB, sB, oB = luapad.GetPath(sD.."/")
      if(not canOperateIn(oB)) then
        luapad.SetStatus("luapad.browse.restrict", "STAT_WR", oB)
        return -- The passed`
      end
      local pB = luapad.OpenTree()
      if(not IsValid(pB)) then
        luapad.SetStatus("luapad.browse.noitem", "STAT_ER", oB)
        return
      end
      pB:PopulateOrigin(oB)
    end):SetImage(luapad.ToIcon(sI))
  end; pMenu:Open()
end

function luapad.SaveScript(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end

  local tS = pT:GetStreamInfo()
  local sD, sN = tS.Path, tS.Name

  -- Configure parameters
  local tV = GLOB_CONFIG.VALDFS
  local bB, sB, oB = luapad.GetPath(sD)

  if(bB) then
    if(not canOperateIn(oB)) then
      luapad.SetStatus("luapad.save.origin", "STAT_ER", oB, sN)
      return
    end
    if(not luapad.IsHere(sN)) then
      luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
      return
    end
    if(not luapad.IsPath(oB..sN)) then
      luapad.SetStatus("luapad.name.reserved", "STAT_ER", oB..sN)
      return
    end
    if(sN:match(tV[1])) then
      luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
      return
    end
    if (table.HasValue(RESTRICTED_FILES, oB .. sN)) then
      luapad.SetStatus("luapad.save.restricted", "STAT_ER", oB, sN)
      return
    end
    -- Read contents and path
    local sF, sC = (sB .. sN), (pT:GetContents() or "")
    -- Check is the file exists
    if (not file.Exists(sF, "DATA")) then
      luapad.SaveAsScript(pT)
    else
      file.Write(sF, sC)
      pT:SetTooltip(oB..sN)
      pS:SetActiveTab(pT)

      if(file.Size(sF, "DATA") == string.len(sC)) then
        luapad.SetStatus("luapad.save.ok", "STAT_OK", oB, sN)
      else
        luapad.SetStatus("luapad.save.fail", "STAT_ER", oB, sN)
      end
    end
  else
    luapad.SetStatus("luapad.save.readonly", "STAT_WR", oB, sN)
  end
end

-- Reads the file of a tab exactly as it is on disk
local function luapadReadTabFile(pT)
  local tS = pT:GetStreamInfo()
  local bB, sB, oB = luapad.GetPath(tS.Path)
  local sR = file.Read((bB and sB or oB)..tS.Name, (bB and "DATA" or "GAME"))
  if(not sR) then luapad.SetStatus("luapad.hex.no_file", "STAT_WR", tS.Path, tS.Name) end
  return sR
end

-- The text view keeps NUL bytes but turns "\r\n" and "\r" into "\n"
local function luapadIsLossy(pT, sC)
  return (not IsValid(pT.HexView) and sC:find("\r", 1, true) ~= nil)
end

--[[
 * Writes raw bytes to the file of a tab, then reloads the tab with them
 * Same restrictions as saving from the text view
]]
function luapad.SaveBytes(vTre, sC)
  if(SERVER) then return false end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return false end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return false end
  local tS, sC = pT:GetStreamInfo(), tostring(sC or "")
  local sN = tS.Name
  local bB, sB, oB = luapad.GetPath(tS.Path)
  if(not bB) then
    luapad.SetStatus("luapad.save.readonly", "STAT_WR", oB, sN); return false
  end
  if(not canOperateIn(oB)) then
    luapad.SetStatus("luapad.save.origin", "STAT_ER", oB, sN); return false
  end
  if(table.HasValue(RESTRICTED_FILES, oB .. sN)) then
    luapad.SetStatus("luapad.save.restricted", "STAT_ER", oB, sN); return false
  end
  local sF = (sB .. sN)
  file.CreateDir(sB); file.Write(sF, sC)
  if(file.Size(sF, "DATA") ~= string.len(sC)) then
    luapad.SetStatus("luapad.save.fail", "STAT_ER", oB, sN); return false
  end
  pT:SetContents(sC) -- Both views show what is on disk now
  if(luapadIsLossy(pT, sC)) then
    luapad.SetStatus("luapad.hex.lossy", "STAT_WR", oB, sN)
  else
    luapad.SetStatus("luapad.hex.saved", "STAT_OK", oB, sN, #sC)
  end
  return true
end

--[[
 * Toggles the hex view inside a tab
 * vTre > Tab reference. Defaults to the active tab
 * bOn  > Force a state. When nil the state is toggled
 * sRaw > Raw bytes to load. Otherwise Shift reads the file, else the tab text
]]
function luapad.SetHexMode(vTre, bOn, sRaw)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end
  local pA = pT:GetTextArea()
  if(not IsValid(pA)) then return end
  local tS, pH = pT:GetStreamInfo(), pT.HexView
  if(bOn == nil) then bOn = not IsValid(pH) end
  if(bOn) then
    if(IsValid(pH)) then return end
    local sC = sRaw
    if(sC == nil and (input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT))) then
      sC = luapadReadTabFile(pT)
    end
    if(sC == nil) then sC = pT:GetContents() end -- Hex is off, so this is the tab text
    pH = vgui.Create("DLuapadHexView", pA)
    if(not IsValid(pH)) then return end
    pH.Overlay, pH.Tab = true, pT
    pH:SetBytes(sC)
    pH:MoveToFront()
    pH.OnMenu = function(self, pMenu)
      pMenu:AddSpacer()
      pMenu:AddOption("Text view", function() luapad.SetHexMode(pT, false) end)
        :SetImage(luapad.ToIcon("page_white_text"))
    end
    pH.Input:RequestFocus()
    pT.HexView, tS.Hexm = pH, true
    luapad.SetStatus("luapad.hex.on", "STAT_OK", tS.Path, tS.Name, #sC)
  else
    if(not IsValid(pH)) then return end
    local sC = pH:GetBytes()
    pH:Remove(); pT.HexView, tS.Hexm = nil, false
    pT:SetContents(sC)
    if(luapadIsLossy(pT, sC)) then
      luapad.SetStatus("luapad.hex.lossy", "STAT_WR", tS.Path, tS.Name)
    else
      luapad.SetStatus("luapad.hex.off", "STAT_OK", tS.Path, tS.Name)
    end
  end
end

function luapad.CloseHex()
  if(SERVER) then return end
  local pB = luapad.HexArea
  if(IsValid(pB)) then pB:Remove() end
  luapad.HexArea = nil
end

--[[
 * Opens the hex side panel for a tab, placed like the file browser
 * vTre > Tab reference. Defaults to the active tab
 * Hold Shift to load the raw bytes from disk instead of the tab text
]]
function luapad.OpenHex(vTre)
  if(SERVER) then return end
  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end
  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then luapad.SetStatus("luapad.hex.no_tab", "STAT_WR"); return end
  local tS, sC = pT:GetStreamInfo(), pT:GetContents()
  if(input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT)) then
    sC = (luapadReadTabFile(pT) or sC)
  end

  luapad.CloseHex()

  -- Same placement as the file browser, using the full golden ratio width
  local nX, nY = pS:GetPos()
  local nW, nH = pS:GetSize()
  local nM = (GLOB_CONFIG.FRACGR * nW)
  local pBase = vgui.Create("DPanel", luapad.Frame)
  if(not IsValid(pBase)) then return end
  luapad.HexArea = pBase
  pBase:DockPadding(2, 2, 2, 2)
  pBase:SetPos(nX + (nW - nM), nY + 22)
  pBase:SetSize(nM, nH - 23)

  -- Close button with the entire span
  local pClose = vgui.Create("DButton", pBase)
  if(not IsValid(pClose)) then return end
  pClose:Dock(LEFT)
  pClose:SetWide(16)
  pClose:SetText("X")
  pClose:SetTooltip("Close")
  function pClose:DoClick() luapad.CloseHex() end

  -- File name, modified flag and size
  local pHead = vgui.Create("DLabel", pBase)
  if(not IsValid(pHead)) then return end
  pHead:Dock(TOP)
  pHead:SetTall(18)
  pHead:DockMargin(4, 0, 0, 2)

  local pHex = vgui.Create("DLuapadHexView", pBase)
  if(not IsValid(pHex)) then return end
  pHex:Dock(FILL)
  pHex.Tab = pT
  pHex:SetBytes(sC)

  local function setHead()
    local sA = GLOB_CONFIG.FFDRPT:format(tS.Path, tS.Name)
    pHead:SetText(sA..(pHex.Modified and " *" or "").."  ("..#pHex.Bytes.." bytes)")
  end

  -- Follow the active tab highlight and close together with the bound tab
  function pBase:Paint(w, h)
    local cB = pHex:GetColor("gui.rowlinebar")
    if(not cB) then return end
    surface.SetDrawColor(cB:Unpack())
    surface.DrawRect(0, 0, w, h)
  end
  function pBase:Think()
    if(not IsValid(pT)) then luapad.CloseHex(); return end
    local cN = pHex:GetColor("gui.rownumbers")
    if(cN) then pHead:SetTextColor(cN) end
  end

  pHex.OnChanged = setHead
  pHex.OnSave = function(self) -- Ctrl+S writes the bytes straight to the file
    if(luapad.SaveBytes(pT, self:GetBytes())) then self.Modified = false; setHead() end
    self.Input:RequestFocus()
  end
  pHex.OnMenu = function(self, pMenu)
    pMenu:AddSpacer()
    pMenu:AddOption("Save to file", function() self:OnSave() end)
      :SetImage(luapad.ToIcon("disk"))
    pMenu:AddOption("Apply to tab", function()
      local sB = self:GetBytes()
      local bL = luapadIsLossy(pT, sB)
      pT:SetContents(sB); self.Modified = false; setHead()
      luapad.SetStatus(bL and "luapad.hex.lossy" or "luapad.hex.applied",
        bL and "STAT_WR" or "STAT_OK", tS.Path, tS.Name)
      self.Input:RequestFocus()
    end):SetImage(luapad.ToIcon("page_go"))
    pMenu:AddOption("Reload from tab", function()
      self:SetBytes(pT:GetContents()); setHead()
    end):SetImage(luapad.ToIcon("arrow_refresh"))
    pMenu:AddOption("Reload from disk", function()
      local sR = luapadReadTabFile(pT)
      if(sR) then self:SetBytes(sR); setHead() end
    end):SetImage(luapad.ToIcon("arrow_down"))
    pMenu:AddSpacer()
    pMenu:AddOption("Close", function() luapad.CloseHex() end)
      :SetImage(luapad.ToIcon("cross"))
  end

  setHead()
  pHex.Input:RequestFocus()
  luapad.SetStatus("luapad.hex.panel", "STAT_OK", tS.Path, tS.Name, #sC)
  return pHex
end

function luapad.SaveAsScript(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end

  local tS = pT:GetStreamInfo()

  luapad.ShowConfirmDialog(
    "You are about to save a file, please enter the desired filename.",
    tS.Path .. tS.Name,
    -- The dialog function which handles the input
    function(sName)
      -- Configure parameters
      local tV = GLOB_CONFIG.VALDFS
      local sD = string.GetPathFromFilename(sName)
      local sN = string.GetFileFromFilename(sName)
      local bB, sB, oB = luapad.GetPath(sD)
      -- In case the folder is relative to data can trigger a save
      if(bB) then
        -- Perform parameter check
        if(not canOperateIn(oB)) then
          luapad.SetStatus("luapad.save.origin", "STAT_ER", oB, sN)
          return
        end
        if(not luapad.IsHere(sN)) then
          luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
          return
        end
        if(not luapad.IsPath(oB..sN)) then
          luapad.SetStatus("luapad.name.reserved", "STAT_ER", oB..sN)
          return
        end
        if(sN:match(tV[1])) then
          luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
          return
        end
        if (table.HasValue(RESTRICTED_FILES, oB .. sN)) then
          luapad.SetStatus("luapad.save.restricted", "STAT_ER", oB, sN)
          return
        end
        -- Produce a folder relative to the data folder
        local sF, sC = (sB .. sN), (pT:GetContents() or "")
        -- Write the actual contents
        file.CreateDir(sB)
        file.Write(sF, sC)
        -- Check if the file exists
        if file.Exists(sF, "DATA") then
          luapad.SetStatus("luapad.save.ok", "STAT_OK", oB, sN)
          tS.Path, tS.Name = oB, sN -- Update path and name
          pT:SetText(sN)
          pT:SetTooltip(oB..sN)
          pS:SetActiveTab(pT)
        else
          luapad.SetStatus("luapad.save.fail", "STAT_ER", oB, sN)
        end
      else
        luapad.SetStatus("luapad.save.readonly", "STAT_WR", oB, sN)
      end
    end, nil, "Save", "Cancel"
  )
end

function luapad.SaveAll()
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local tI = pS:GetItems()
  local nI, nU = #tI, 0
  if(nI <= 0) then return end
  local tV = GLOB_CONFIG.VALDFS

  for iT = 1, nI do
    local cT = tI[iT].Tab
    if(IsValid(cT)) then
      local tS = cT:GetStreamInfo()
      local sD, sN = tS.Path, tS.Name
      local bB, sB, oB = luapad.GetPath(sD)
      if(bB) then
        if(not canOperateIn(oB)) then
          luapad.SetStatus("luapad.save.origin", "STAT_ER", oB, sN)
          return -- First unsuccessful file
        end
        if(not luapad.IsHere(sN)) then
          luapad.SetStatus("luapad.name.missing", "STAT_ER", sN)
          return -- First unsuccessful file
        end
        if(not luapad.IsPath(oB..sN)) then
          luapad.SetStatus("luapad.name.reserved", "STAT_ER", oB..sN)
          return -- First unsuccessful file
        end
        if(sN:match(tV[1])) then
          luapad.SetStatus("luapad.name.invalid", "STAT_ER", sN)
          return -- First unsuccessful file
        end
        if (table.HasValue(RESTRICTED_FILES, oB .. sN)) then
          luapad.SetStatus("luapad.save.restricted", "STAT_ER", oB, sN)
          return -- First unsuccessful file
        end
        local sF, sC = (sB .. sN), (cT:GetContents() or "")
        file.CreateDir(sB); file.Write(sF, sC)
        if(file.Exists(sF, "DATA")) then
          nU = nU + 1
        else
          luapad.SetStatus("luapad.save.all_fail", "STAT_ER", oB, sN, nU, nI)
          return -- First unsuccessful file
        end
      end
    end
  end

  -- In case the loop is executed
  if(nU <= 0) then -- All tabs are not from the data folder
    luapad.SetStatus("luapad.save.all_none", "STAT_WR")
  else -- Not every tab may be from the data folder
    luapad.SetStatus("luapad.save.all_ok", "STAT_OK", nU, nI)
  end
end

--[[
 * Delete the associated file with a given tab
 * Tab reference to be deleted. Defaults to active
]]
function luapad.DeleteScript(vTre)
  if(SERVER) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local pT = pS:GetTabSwitch(vTre)
  if(not IsValid(pT)) then return end

  local tS = pT:GetStreamInfo()

  luapad.ShowConfirmDialog(
    "Confirm deletion of the file: ".. tS.Path .. tS.Name, nil,
    function()
      local sD, sN = tS.Path, tS.Name
      local bB, sB, oB = luapad.GetPath(sD)

      if(bB) then

        if(not canOperateIn(oB)) then
          luapad.SetStatus("luapad.delete.origin", "STAT_ER", oB, sN)
          return
        end

        local sF = (sB .. sN)

        if (not file.Exists(sF, "DATA")) then
          luapad.SetStatus("luapad.delete.missing", "STAT_WR", oB, sN)
          return
        else
          if (table.HasValue(RESTRICTED_FILES, oB .. sN)) then
            luapad.SetStatus("luapad.delete.restricted", "STAT_ER", oB, sN)
            return
          end

          file.Delete(sF)

          if file.Exists(sF, "DATA") then
            luapad.SetStatus("luapad.delete.fail", "STAT_ER", oB, sN)
          else
            luapad.SetStatus("luapad.delete.ok", "STAT_OK", oB, sN)
          end
        end
      else
        luapad.SetStatus("luapad.delete.readonly", "STAT_WR", oB, sN)
      end
    end, nil, "Delete", "Cancel"
  )
end

function luapad.RunScriptClient(vTre)
  local user = LocalPlayer()
  if(SERVER or not canUserAccess(user)) then return end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local cT = pS:GetTabSwitch(vTre)
  if(not IsValid(cT)) then return end

  local sC = cT:GetContents()
  local tS = cT:GetStreamInfo()
  local sD, sN = tS.Path, tS.Name

  local sI = GLOB_CONFIG.MSGCAL:format(user:Nick(), "Client")..
             GLOB_CONFIG.FFDRPT:format(getString(sD, sN))

  runScriptHandler(sC, sI, luapad.SetStatus)
end

function luapad.RunScriptServer(vTre, bCon)
  local user = LocalPlayer()
  if(SERVER or not canUserAccess(user)) then return end

  local sA = GLOB_CONFIG.ADDONN[2]..".Upload"
  if(not canUserAcceptStream(user, sA)) then
    luapad.SetStatus("luapad.execute.denied", "COMS_WR")
    return
  end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local cT = pS:GetTabSwitch(vTre)
  if(not IsValid(cT)) then return end

  local sC = cT:GetContents()

  if(not canWriteString(sC)) then
    luapad.SetStatus("luapad.execute.too_big", "COMS_WR")
    return
  end

  local tS = cT:GetStreamInfo()
  local sD, sN = tS.Path, tS.Name
  local sI = GLOB_CONFIG.MSGCAL:format(user:Nick(), "Server")
           ..GLOB_CONFIG.FFDRPT:format(getString(sD, sN))

  net.Start(sA)
  net.WriteString(sC)
  net.WriteString(sI)
  net.WriteBool(bCon)
  net.SendToServer()
end

function luapad.RunScriptBroadcast(vTre)
  local user = LocalPlayer()
  if(SERVER or not canUserAccess(user)) then return end

  local sA = GLOB_CONFIG.ADDONN[2]..".UploadClient"
  if(not canUserAcceptStream(user, sA)) then
    luapad.SetStatus("luapad.execute.denied", "COMS_WR")
    return
  end

  local pS = luapad.PropertySheet
  if(not IsValid(pS)) then return end

  local cT = pS:GetTabSwitch(vTre)
  if(not IsValid(cT)) then return end

  local sC = cT:GetContents()

  if(not canWriteString(sC)) then
    luapad.SetStatus("luapad.execute.too_big", "COMS_WR")
    return
  end

  local tS = cT:GetStreamInfo()
  local sD, sN = tS.Path, tS.Name
  local sI = GLOB_CONFIG.MSGCAL:format(user:Nick(), "Broadcast")..
             GLOB_CONFIG.FFDRPT:format(getString(sD, sN))

  net.Start(sA)
  net.WriteString(sC)
  net.WriteString(sI)
  net.SendToServer()
end

concommand.Add(GLOB_CONFIG.ADDONN[1], luapad.Toggle)
