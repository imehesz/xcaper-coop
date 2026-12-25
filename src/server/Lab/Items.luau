-- Who carries what. One thing per player, held over the head.
-- item = { root = part, home = CFrame, kind = "Shape" or "Key", holder = player or nil }
local Items = {}
Items.__index = Items

function Items.new() return setmetatable({ held = {} }, Items) end

function Items:holding(player) return self.held[player] end

function Items:take(player, item)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or self.held[player] or item.holder then return false end
	self.held[player], item.holder = item, player
	item.root.Anchored = false
	local weld = Instance.new("Weld")
	weld.Name, weld.Part0, weld.Part1, weld.C0 = "Carry", root, item.root, CFrame.new(0, 4.4, 0)
	weld.Parent = item.root
	player:SetAttribute("Carry", item.kind)
	return true
end

-- Put it down at cf, or back where it came from.
function Items:release(player, cf)
	local item = self.held[player]
	if not item then return nil end
	self.held[player], item.holder = nil, nil
	player:SetAttribute("Carry", nil)
	local weld = item.root:FindFirstChild("Carry")
	if weld then weld:Destroy() end
	item.root.Anchored = true
	item.root.AssemblyLinearVelocity = Vector3.zero
	item.root.CFrame = cf or item.home
	return item
end

return Items
