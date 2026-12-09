table.merge( item, thing )

-- Creates an item, applying the difficulty ammo multiplier if it is ammo.
function item.new_ammo( id )
	local it = item.new( id )
	if it.itype == ITEMTYPE_AMMO then
		it.amount = math.floor( it.amount * diff[ DIFFICULTY ].ammofactor + 0.5 )
	end
	return it
end

function item:can_mod( c, tech_bonus )
	if not string.match(c,"^[A-Z]$") then return false end
	if self.flags[ IF_UNIQUE ] and ( not self.flags[ IF_MODABLE ] ) then return false end
	if self.flags[ IF_NONMODABLE ] then return false end
	if ( not player:has_property( "MOD_EXPERT") ) and ( self.flags[ IF_UNIQUE ] ) then return false end

	local sum = 0
	for c = string.byte("A"), string.byte("Z") do
		sum = sum + self:get_mod( string.char(c) )
	end

	if self.flags[ IF_ASSEMBLED ] then
		if tech_bonus < (sum + 2) then return false end
	end

	if self.flags[ IF_SINGLEMOD ] and (sum > 0) then return false end

	local max = 0
	if self.itype == ITEMTYPE_RANGED then
		max = 1 + 2 * tech_bonus
	elseif self.itype == ITEMTYPE_MELEE then
		max = 1 + player:get_property( "MELEE_MODCAP_MULTIPLIER", 1 ) * tech_bonus
	elseif self.itype == ITEMTYPE_ARMOR then
		max = 1 + player:get_property( "ARMOR_MODCAP_MULTIPLIER", 1 ) * tech_bonus
	elseif self.itype == ITEMTYPE_BOOTS then
		max = 1 + player:get_property( "BOOTS_MODCAP_MULTIPLIER", 1 ) * tech_bonus
	end

	if sum >= max then return false end

	local modlevel_bonus = nil
	local modlevel_base = 0
	if self.itype == ITEMTYPE_RANGED then
		modlevel_base = 2
		modlevel_bonus = player:get_property( "RANGED_MODLEVEL_BONUS", 0 )
	elseif self.itype == ITEMTYPE_MELEE then
		modlevel_bonus = player:get_property( "MELEE_MODLEVEL_BONUS", 0 )
	elseif self.itype == ITEMTYPE_ARMOR then
		modlevel_bonus = player:get_property( "ARMOR_MODLEVEL_BONUS", 0 )
	elseif self.itype == ITEMTYPE_BOOTS then
		modlevel_bonus = player:get_property( "BOOTS_MODLEVEL_BONUS", 0 )
	else
		return false
	end

	local max_mod_level = 1 + modlevel_base + modlevel_bonus
	if self:get_mod(c) >= max_mod_level then return false end

	return true
end

function item:add_mod( c, tech_bonus )
	if not self:can_mod( c, tech_bonus ) then return false end
	self.flags[ IF_MODIFIED ] = true
	self:set_mod( c, self:get_mod(c) + 1 )
	return true
end	  

function item:clear_mods()
	for c=string.byte("A"),string.byte("Z") do
		self:set_mod( string.char(c), 0 )
	end
end

function item:is_damaged()
	if self.flags[ IF_NOREPAIR ] then return false end
	return self.durability < self.maxdurability
end

function item:fix( amount )
	if amount == nil then
		self.durability = self.maxdurability
		return true
	else
		self.durability = math.min(self.maxdurability, self.durability + amount)
		return not self:is_damaged()
	end
end

function item:get_mods()
	local mods = {}
	for c=string.byte("A"),string.byte("Z") do
		local count = self:get_mod(string.char(c))
		if count > 0 then
			mods[string.char(c)] = count
		end
	end
	return mods
end

function item:get_mod_ids()
	local mods = {}

	local function find( mod_letter )
		for _,i in ipairs( items ) do
			if i.mod_letter == mod_letter then
				return i.id
			end
		end
		return nil
	end

	for c=string.byte("A"),string.byte("Z") do
		local count = self:get_mod(string.char(c))
		if count > 0 then
			local id = find( string.char(c) )
			if id then table.insert( mods, id ) end
		end
	end
	return mods
end

function item:can_overcharge( msg )
	if self.flags[ IF_FIREDESTROY ] then
		ui.msg("The "..self.name.." is already overcharged!")
		return false
	end
	if self.ammo ~= self.ammomax then
		ui.msg("You need a full magazine to overcharge the "..self.name.."!")
		return false
	end
	if not ui.confirm("Are you sure you want to overcharge the "..self.name.."? "..msg) then
		ui.msg("Chicken.")
		return false
	end
	self.flags[ IF_FIREDESTROY ] = true
	self.flags[ IF_NOUNLOAD ]    = true
	ui.msg("You overcharge the "..self.name.."!")
	self.name          = "overcharged "..self.name
	return true
end

function item:find_mod_array( nextmod, techbonus )
	if self.flags[ IF_ASSEMBLED ] then return nil end
	if not self.flags[ IF_MODIFIED ] then return nil end

	local function match( sig,mod_array_proto )
		if sig ~= mod_array_proto.sig then return false end
		if mod_array_proto.request_id and mod_array_proto.request_id ~= self.id then return false end
		if mod_array_proto.request_type and mod_array_proto.request_type ~= self.itype then return false end
		if mod_array_proto.Match and not mod_array_proto.Match(self) then return false end
		if mod_array_proto.level and mod_array_proto.level > techbonus then return false end
		return true
	end


	local mods = self:get_mods()
	if mods[nextmod] then
		mods[nextmod] = mods[nextmod] + 1
	else
		mods[nextmod] = 1
	end
	local modsig = core.mod_list_signature( mods )


	local found_mod_array = nil
	for _,ma in ipairs(mod_arrays) do
		if match(modsig,ma) then
			found_mod_array = ma
			break
		end
	end

	return found_mod_array
end

function item:apply_mod_array( ma )
	if not ma then return end
	ma.OnApply(self)
	self.color = LIGHTCYAN
	self.flags[ IF_MODIFIED ] = false
	self.flags[ IF_ASSEMBLED ] = true
	self:clear_mods()
	player:add_assembly( ma.id )
	player:add_history("On @1 he assembled a "..ma.name.."!")
end

function item:reset_resistances()
	local presist = self.__proto.resist
	if presist then
		self.resist.bullet   = core.resolve_resist( presist.bullet or 0 )
		self.resist.shrapnel = core.resolve_resist( presist.shrapnel or 0 )
		self.resist.melee    = core.resolve_resist( presist.melee or 0 )
		self.resist.fire     = core.resolve_resist( presist.fire or 0 )
		self.resist.acid     = core.resolve_resist( presist.acid or 0 )
		self.resist.plasma   = core.resolve_resist( presist.plasma or 0 )
		self.resist.cold     = core.resolve_resist( presist.cold or 0 )
		self.resist.poison   = core.resolve_resist( presist.poison or 0 )
	else
		self.resist.bullet   = 0
		self.resist.shrapnel = 0
		self.resist.melee    = 0
		self.resist.fire     = 0
		self.resist.acid     = 0
		self.resist.plasma   = 0
		self.resist.cold     = 0
		self.resist.poison   = 0
	end		
end

setmetatable(item,getmetatable(thing))
