local _, addon = ...

local lineTypes = Enum.TooltipDataLineType

local function ReadSchematic(spellID)
    if issecretvalue(spellID) or type(spellID) ~= "number" or spellID <= 0 then
        return nil
    end

    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, spellID, false)
    if ok and type(schematic) == "table" and schematic.recipeID == spellID
        and type(schematic.reagentSlotSchematics) == "table" then
        return schematic
    end
end

local function GetTooltipSpellID(line)
    local lineType = line.type
    if issecretvalue(lineType) then
        return nil
    end

    if lineType == lineTypes.NestedBlock and not issecretvalue(line.tooltipType)
        and line.tooltipType == Enum.TooltipDataType.Spell then
        return line.tooltipID
    end

    if lineType == lineTypes.ItemSpellTriggerLearn or lineType == lineTypes.LearnableSpell then
        return line.spellID
    end
end

local function ReadTooltipSchematic(lines)
    for _, line in ipairs(lines) do
        if not issecretvalue(line) then
            local schematic = ReadSchematic(GetTooltipSpellID(line))
            if schematic then
                return schematic
            end
        end
    end
end

function addon.ResolveRecipe(itemID, lines)
    local mappedSpellID = addon.RecipeItems[itemID]
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if not mappedSpellID and classID ~= Enum.ItemClass.Recipe then
        return nil
    end

    local schematic = ReadTooltipSchematic(lines) or ReadSchematic(mappedSpellID)
    if not schematic then
        local _, itemSpellID = C_Item.GetItemSpell(itemID)
        schematic = ReadSchematic(itemSpellID)
    end

    if schematic then
        return schematic
    end
    return nil, "recipeUnavailable", mappedSpellID ~= nil
end
