
local addonId, platerInternal = ...

---@type detailsframework
local DF = DetailsFramework
local _

function platerInternal.CreateSearchOptions()
    local searchFrame = PlaterOptionsPanelContainerSearchFrame
    local OTTFrame = PlaterNameplatesOverTheTopFrame
    local mainFrame = PlaterOptionsPanelContainer

    --before creating the search options, we need to create load all other tabs that has load on demand and did not load yet
    searchFrame.TabsToLoad_Funtions = {}
    local bHasLoadOnDemand = false

    for tabName, bLoadState in pairs(platerInternal.LoadOnDemand_IsLoaded) do
        if (not bLoadState) then
            if (platerInternal.CreateSearchOptions ~= platerInternal.LoadOnDemand_LoadFunc[tabName]) then
                table.insert(searchFrame.TabsToLoad_Funtions, platerInternal.LoadOnDemand_LoadFunc[tabName])
                bHasLoadOnDemand = true
            end
        end
    end

    --check if there's any tab to load and if it's not already loading
    if (bHasLoadOnDemand and not searchFrame.bIsLoadingOnDemand) then
        searchFrame.bIsLoadingOnDemand = true

        --execute the load function for each tab with a delay of 50ms
        local totalTabsToLoad = #searchFrame.TabsToLoad_Funtions
        for i = 1, totalTabsToLoad do
            local func = searchFrame.TabsToLoad_Funtions[i]
            if (i == 1) then
                C_Timer.After(0, func)
            else
                C_Timer.After(0.05 * i, func)
            end
        end

        if (not searchFrame.TimeBar) then
            local texture = [[Interface\AddOns\Plater\images\bar_skyline]]
            local timeBar = DF:CreateTimeBar(searchFrame, texture, 500, 30, 0, "timeBarLoadOnDemand", "$parentLoadOnDemandTimeBar")
            timeBar:SetPoint("center", 0, 0)
            timeBar:SetHook("OnTimerEnd", function()
                timeBar:Hide()
                platerInternal.CreateSearchOptions()
            end)
            searchFrame.TimeBar = timeBar
        end

        searchFrame.TimeBar:SetTimer((totalTabsToLoad + 1) * 0.05)
        return
    end

    if (bHasLoadOnDemand) then
        --there still some tabs to load, wait for them to load
        searchFrame.TimeBar:SetTimer(0.05)
        return
    end

    --already loaded? return
    if (platerInternal.LoadOnDemand_IsLoaded.SearchOptions) then
        return
    end

    local startX, startY, heightSize = 10, platerInternal.optionsYStart, 755

    --templates
    local options_text_template = DF:GetTemplate ("font", "OPTIONS_FONT_TEMPLATE")
    local options_dropdown_template = DF:GetTemplate ("dropdown", "OPTIONS_DROPDOWN_TEMPLATE")
    local options_switch_template = DF:GetTemplate ("switch", "OPTIONS_CHECKBOX_TEMPLATE")
    local options_slider_template = DF:GetTemplate ("slider", "OPTIONS_SLIDER_TEMPLATE")
    local options_button_template = DF:GetTemplate ("button", "OPTIONS_BUTTON_TEMPLATE")    

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	--~search panel
	local searchBox = DF:CreateTextEntry (searchFrame, function()end, 156, 20, "serachTextEntry", _, _, DF:GetTemplate ("dropdown", "PLATER_DROPDOWN_OPTIONS"))
	searchBox:SetAsSearchBox()
	searchBox:SetJustifyH("left")
	searchBox:SetPoint(10, -145)

	--create a search box in the main tab
	local mainSearchBox = DF:CreateTextEntry(OTTFrame, function()end, 156, 20, "mainSearchTextEntry", _, _, DF:GetTemplate("dropdown", "PLATER_DROPDOWN_OPTIONS"))
	mainSearchBox:SetAsSearchBox()
	mainSearchBox:SetJustifyH("left")
	mainSearchBox:SetPoint("topleft", PlaterOptionsPanelFrame, "topleft", 10, -110)

	local optionsWildCardFrame = CreateFrame("frame", "$parentWildCardOptionsFrame", searchFrame, BackdropTemplateMixin and "BackdropTemplate")
	optionsWildCardFrame:SetAllPoints()

	local function matches(setting, query, language)
		--Group names are internal layout keys. Only search visible controls.
		if setting.type == "group" or type(setting.name) ~= "string" then
			return false
		end

		local name = setting.name
		local phrase = name:match("@(.-)@") or name
		local displayName = language[phrase] or name
		return displayName:lower():find(query, 1, true) or (displayName ~= name and name:lower():find(query, 1, true))
	end

	local function addTabMatches(options, settings, header, query, language)
		local label
		local showHeader = true
		for _, setting in ipairs(settings) do
			if not setting.hidden and not setting.novolatile then
				if setting.type == "label" then
					label = setting
				elseif matches(setting, query, language) then
					if showHeader then
						if #options > 0 then
							options[#options+1] = {type = "label", get = function() return "" end, text_template = options_text_template}
						end
						options[#options+1] = {type = "label", get = function() return header end, text_template = {color = "gold", size = 14, font = DF:GetBestFontForLanguage()}}
						showHeader = false
					end

					--BuildMenuVolatile writes .widget onto each entry. Leave the original tab's bindings intact.
					if label then
						options[#options+1] = CopyTable(label, true)
						label = nil
					end
					options[#options+1] = CopyTable(setting, true)
				end
			end
		end
	end

	searchBox:SetHook("OnEnterPressed", function()
		local options = {}
		local query = string.lower(searchBox.text)

		if query ~= "" then
			local language = DF.Language.GetLanguageTable(addonId)
			--Use tab order even when the user opened some on-demand tabs before Search.
			for index, tabFrame in ipairs(mainFrame.AllFrames) do
				local settings = PlaterOptionsPanelFrame.AllSettingsTable[tabFrame]
				if settings then
					addTabMatches(options, settings, mainFrame.AllButtons[index].button.text:GetText(), query, language)
				end
			end
		end

		options.always_boxfirst = true
		options.language_addonId = addonId
		options.Name = "Plater Search Options"
		DF:BuildMenuVolatile(searchFrame, options, startX, startY-30, heightSize+40, false, options_text_template, options_dropdown_template, options_switch_template, true, options_slider_template, options_button_template, platerInternal.OptionsGlobalCallback)
	end)

	mainSearchBox:SetHook("OnEnterPressed", function()
		local searchText = mainSearchBox.text
		searchBox:SetText(searchText)
		searchBox:RunHooksForWidget("OnEnterPressed")
		mainFrame:SelectTabByName("SearchFrame")
	end)

    platerInternal.LoadOnDemand_IsLoaded.SearchOptions = true
	platerInternal.CreateSearchOptions = function() end
end