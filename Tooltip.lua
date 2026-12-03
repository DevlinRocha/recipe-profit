local _, addon = ...

local messages = {
    missingPrice = "Missing Auctionator prices",
    reagentChoice = "Reagent choice required",
    recipeUnavailable = "Recipe data unavailable",
    untradeableOutput = "No auctionable output",
    untradeableReagent = "Reagent has no auction price",
}

local labelColor = NORMAL_FONT_COLOR
local positiveColor = GREEN_FONT_COLOR
local negativeColor = RED_FONT_COLOR
local neutralColor = GRAY_FONT_COLOR
local pending = {}
local noLines = {}

local function IsItemID(value)
    return not issecretvalue(value) and type(value) == "number" and value > 0
end

local function GetItemID(tooltip, data)
    if IsItemID(data.id) then
        return data.id
    end

    -- Auction browse tooltips can be built from an item key before a link is cached.
    local info = tooltip:GetProcessingTooltipInfo()
    if info and info.getterName == "GetItemKey" and info.getterArgs and IsItemID(info.getterArgs[1]) then
        return info.getterArgs[1]
    end

    local _, itemLink = tooltip:GetItem()
    if not issecretvalue(itemLink) and type(itemLink) == "string" then
        local itemID = tonumber(itemLink:match("item:(%d+)"))
        if IsItemID(itemID) then
            return itemID
        end
    end
end

local function ReagentLabel(text)
    return (text:gsub("：", ":"):gsub("%%[%d%$]*s.*$", ""):match("^%s*(.-)[%s:]*$"))
end

local reagentLabels = { Reagents = true }
for _, label in pairs({ SPELL_REAGENTS, REAGENTS }) do
    local prefix = ReagentLabel(label)
    if prefix ~= "" then
        reagentLabels[prefix] = true
    end
end

local function GetReadableText(value)
    if not issecretvalue(value) and type(value) == "string" and value:find("%S") then
        return value
    end
end

local function FindReagentLine(lines)
    for index = #lines, 1, -1 do
        local line = lines[index]
        if not issecretvalue(line) then
            local text = GetReadableText(line.leftText)
            if text then
                local cleanText = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("：", ":")
                local label = cleanText:match("^%s*([^:\r\n]+)")
                if label and reagentLabels[ReagentLabel(label)] then
                    local nextLine = lines[index + 1]
                    -- A stand-alone heading may be followed by a separate, wrapped material list.
                    if reagentLabels[ReagentLabel(cleanText)] and not GetReadableText(line.rightText)
                        and nextLine and not issecretvalue(nextLine)
                        and not issecretvalue(nextLine.type) and nextLine.type == Enum.TooltipDataLineType.None
                        and GetReadableText(nextLine.leftText) then
                        return nextLine
                    end
                    return line
                end
            end
        end
    end
end

local function AddProfitLine(tooltip, row)
    local profit, reason = nil, row.reason
    if row.schematic then
        profit, reason = addon.GetProfit(row.schematic)
    end

    local value, color
    if profit == nil then
        value, color = messages[reason], neutralColor
    elseif profit == 0 then
        value, color = "0", neutralColor
    else
        local sign = profit > 0 and "+" or "-"
        value = sign .. C_CurrencyInfo.GetCoinTextureString(math.abs(profit))
        color = profit > 0 and positiveColor or negativeColor
    end

    tooltip:AddDoubleLine("Crafted Profit:", value, labelColor.r, labelColor.g, labelColor.b, color.r, color.g, color.b)
end

local function PrepareProfitLine(tooltip, data)
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) or tooltip:IsForbidden()
        or issecretvalue(data) or data ~= tooltip:GetPrimaryTooltipData() then
        return
    end

    pending[tooltip] = nil
    local itemID = GetItemID(tooltip, data)
    if not itemID then
        return
    end

    local lines = data.lines
    if issecretvalue(lines) or type(lines) ~= "table" then
        lines = noLines
    end

    local schematic, reason, mapped = addon.ResolveRecipe(itemID, lines)
    if not schematic and not reason then
        return
    end

    local afterLine = FindReagentLine(lines)
    if not schematic and not mapped and not afterLine then
        return
    end
    pending[tooltip] = { data = data, afterLine = afterLine, schematic = schematic, reason = reason }
end

local function AddAfterReagents(tooltip, line)
    local row = pending[tooltip]
    if row and not issecretvalue(line) and row.afterLine == line then
        pending[tooltip] = nil
        AddProfitLine(tooltip, row)
    end
end

local function AddAfterItem(tooltip, data)
    local row = pending[tooltip]
    if row and not issecretvalue(data) and row.data == data then
        pending[tooltip] = nil
        AddProfitLine(tooltip, row)
    end
end

TooltipDataProcessor.AddTooltipPreCall(Enum.TooltipDataType.Item, PrepareProfitLine)
TooltipDataProcessor.AddLinePostCall(TooltipDataProcessor.AllTypes, AddAfterReagents)
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddAfterItem)
