--!strict
-- Custom analytics events (build prompt 7): phase lengths, stages reached,
-- clues needed for 95%, how often the Core picks and why, spelling help.
-- AnalyticsService only sends from the server in a published game; in Studio
-- and tests the calls are counted here (Analytics.counts) and nothing is sent.
-- No words, scores of words or player text ever go in an event.
local RunService = game:GetService("RunService")

local Analytics = {}

Analytics.counts = {} :: { [string]: number }
Analytics.last = nil :: any
Analytics.enabled = true

local FIELD_KEYS = { "CustomField01", "CustomField02", "CustomField03" }

local service: any = nil
local function get(): any
	if service == nil then
		local ok, s = pcall(function()
			return game:GetService("AnalyticsService")
		end)
		service = if ok and s then s else false
	end
	return service or nil
end

function Analytics.log(player: Player, name: string, value: number?, fields: { string }?)
	Analytics.counts[name] = (Analytics.counts[name] or 0) + 1
	Analytics.last = { player = player, name = name, value = value or 1, fields = fields }
	if not Analytics.enabled or RunService:IsStudio() then
		return
	end
	local s = get()
	if not s then
		return
	end
	local custom = nil
	if fields and #fields > 0 then
		custom = {}
		for i, f in fields do
			local key = FIELD_KEYS[i]
			if key then
				custom[(Enum.AnalyticsCustomFieldKeys :: any)[key].Name] = string.sub(tostring(f), 1, 40)
			end
		end
	end
	task.spawn(function()
		pcall(function()
			s:LogCustomEvent(player, name, value or 1, custom)
		end)
	end)
end

function Analytics.reset()
	Analytics.counts = {}
	Analytics.last = nil
end

return Analytics
