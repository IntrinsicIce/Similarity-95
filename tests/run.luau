-- Unit suite. Step 0: proves the harness and the mocks load; the rules and
-- word tests join in Phase 1.
--   lune run tests/run
local H = require("./harness")
local Mock = require("./mock_roblox")

H.test("the test harness and the Roblox mock load", function()
	H.truthy(type(H.test) == "function", "harness has no test()")
	H.truthy(Mock ~= nil, "mock_roblox did not load")
end)

if not H.summary() then
	require("@lune/process").exit(1)
end
