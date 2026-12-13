-- Server boot for Hit 95! (one place: the Atrium lobby and the chambers).
-- Only background loops have start(); actions have their own names
-- (handoff 11.2).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Core = script:WaitForChild("Core")
local WordData = require(Core:WaitForChild("WordData"))
local Spelling = require(Core:WaitForChild("Spelling"))

local t0 = os.clock()
local dataFolder = ServerStorage:WaitForChild("WordData")
WordData.init(function(name)
	return require(dataFolder:WaitForChild(name))
end)
print(string.format("[Hit95] word data ready in %.2f s (%d words)", os.clock() - t0, WordData.count()))
task.spawn(function()
	local t1 = os.clock()
	Spelling.build(1500)
	print(string.format("[Hit95] spelling help ready in %.1f s", os.clock() - t1))
end)

local DataService = require(script:WaitForChild("Services"):WaitForChild("DataService"))
local LobbyBuilder = require(script:WaitForChild("World"):WaitForChild("LobbyBuilder"))
local TableService = require(script:WaitForChild("Game"):WaitForChild("TableService"))
local CoreLabService = require(script:WaitForChild("Game"):WaitForChild("CoreLabService"))
local DailyWord = require(script:WaitForChild("Game"):WaitForChild("DailyWord"))
local Inventory = require(script:WaitForChild("Services"):WaitForChild("Inventory"))
local CrateService = require(script:WaitForChild("Game"):WaitForChild("CrateService"))
local Progress = require(script:WaitForChild("Services"):WaitForChild("Progress"))
local WordBook = require(script:WaitForChild("Services"):WaitForChild("WordBook"))
local Leaderboards = require(script:WaitForChild("Services"):WaitForChild("Leaderboards"))
local Tutorial = require(script:WaitForChild("Services"):WaitForChild("Tutorial"))
local Monetization = require(script:WaitForChild("Services"):WaitForChild("Monetization"))
local AdminService = require(script:WaitForChild("Services"):WaitForChild("AdminService"))
local ReportService = require(script:WaitForChild("Services"):WaitForChild("ReportService"))
local GameAdmin = require(script:WaitForChild("Game"):WaitForChild("GameAdmin"))

LobbyBuilder.setupLighting()
local lobby = LobbyBuilder.build(workspace)
DataService.init()
Inventory.init()
Progress.init()
WordBook.init(WordData)
WordBook.onTitle = Inventory.dress
CrateService.init()
Monetization.init()
Leaderboards.init()
DailyWord.init()
Tutorial.init()
TableService.init(lobby)
CoreLabService.init()
-- admin and score reports: trolls stay out of games, seated admins see no words
AdminService.inGame = TableService.inGame
AdminService.init()
ReportService.lastTurnOf = TableService.lastTurnFor
ReportService.init(AdminService.isAdmin, TableService.seated)
GameAdmin.init()
-- (every start() hands its loop to its own thread and returns at once)
TableService.start()
DataService.start()
Leaderboards.start()
GameAdmin.start()

Players.CharacterAutoLoads = true
print("[Hit95] server ready")
