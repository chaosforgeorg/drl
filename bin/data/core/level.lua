function level:flood_tile( pos, cell, destroy )
	local cell_data = cells[ level:get_cell( pos ) ]
	if not cell_data.flags[ CF_CRITICAL ] then
		level:set_cell_and_hp( pos, cell )
		if destroy then 
			if not cell_data.flags[ CF_LIQUID ] and cell_data.OnDestroy then cell_data.OnDestroy(pos) end
			level:try_destroy_item( pos )
		end
	end
end

-- Starts fluid_id flooding from source, spreading one front step inside
-- target every tick_rate ticks ( see perk_incremental_flood ). A flood of
-- fluid_id already in progress gains source as another front cell, and
-- takes target and tick_rate unless it already covers the whole level.
function level:start_flood( fluid_id, source, target, tick_rate )
	local floods = self.data.floods
	if not floods then
		floods = {}
		self.data.floods = floods
		self:add_perk( "perk_incremental_flood" )
	end
	local flood
	for _,active in ipairs( floods ) do
		if active.fluid == fluid_id then
			flood = active
			break
		end
	end
	if not flood then
		table.insert( floods, {
			fluid     = fluid_id,
			timer     = 0,
			tick_rate = tick_rate,
			target    = target:clone(),
		} )
	elseif flood.target:size() < self:get_area():size() then
		flood.target    = target:clone()
		flood.tick_rate = tick_rate
	end
	self:set_cell_and_hp( source, fluid_id )
	self:set_light_flag( source, LFFLOOD, true )
	self:recalc_fluids()
end

-- Keeps the floods started with level:start_flood out of fluid_id cells, so
-- that they never overwrite a dominant flood of fluid_id.
function level:yield_floods_to( fluid_id )
	self.data.flood_blocked = generator.merge_cell_lists( generator.cell_lists[ CELLSET_WALLS ], { cells[ fluid_id ].nid } )
end

function level:is_flooding( fluid_id )
	local floods = self.data.floods
	if not floods then return false end
	for _,flood in ipairs( floods ) do
		if flood.fluid == fluid_id then return true end
	end
	return false
end


function level:destroy_to( c, cell_id, opt_style )
	local cell = cells[ level.map[ c ] ]
	if not cell.flags[ CF_NOCHANGE ] then
		level:set_cell_and_hp( c, cell_id )
		if opt_style and opt_style > 0 then
			level:set_raw_style( c, opt_style - 1 )
		end
		return true
	end
	return false
end

function level:get_being_table( dlevel, weights, reqs, dmod )
	local dmod   = dmod or math.clamp( (DIFFICULTY-2)*3, 0, 6 )
	local danger = dlevel or self.danger_level
	local list   = weight_table.new()

	for _,b in ipairs(beings) do
		if b.weight > 0	and danger+dmod >= b.min_lev and danger+dmod <= b.max_lev then
			if core.proto_reqs_met( b, reqs ) then
				local weight = core.proto_weight( b, weights )
				if weight > 0 then
					list:add( b, weight )
				end
			end
		end
	end

	for _,bg in ipairs(being_groups) do
		if bg.weight > 0 and danger+dmod >= bg.min_lev and danger+dmod <= bg.max_lev then
			if core.proto_reqs_met( bg, reqs ) then
				local weight = core.proto_weight( bg, weights )
				if weight > 0 then
					list:add( bg, weight )
				end
			end
		end
	end
	return list
end

function level:pick_empty_coord( params )
	local flags   = params.flags or { EF_NOBEINGS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }
	local area    = params.area
	local cell    = params.cell
	local exclude = params.exclude
	local safe    = params.safe or 0
	local limit   = params.limit or 10000

	local function roll_coord()
		if cell then
			return self:random_empty_coord( flags, cell, area )
		end
		return self:random_empty_coord( flags, area )
	end

	local player_placed = player.parent == self

	local function invalid_coord( where )
		if not where then return false end
		if exclude and exclude:contains( where ) then return true end
		return safe > 0 and player_placed and player:distance_to( where ) <= safe
	end

	local where = roll_coord()
	if not invalid_coord( where ) then return where end
	repeat
		where = roll_coord()
		limit = limit - 1
		if limit <= 0 then
			core.warning("level:pick_empty_coord - could not find a valid spot, aborting!")
			return nil
		end
	until not invalid_coord( where )
	return where
end

function level:get_item_table( dlevel, weights, reqs, global )
	local danger       = dlevel or self.danger_level
	local allow_exotic = self.danger_level > DIFFICULTY
	local allow_unique = self.danger_level > DIFFICULTY+3
	if reqs and reqs.tags and reqs.tags == "special" then
		allow_exotic = true
	end
	local list         = weight_table.new()
	local greqs        = nil
	local gweights	   = nil
	if global then
		local linfo = player.episode[ level.index ]
		if linfo then
			greqs    = linfo.reqs
			gweights = linfo.weights
		end
	end
	for _,i in ipairs(items) do
		if i.weight > 0 and danger >= i.level and danger <= i.max_level then
			if (not i.is_exotic or allow_exotic) and (not i.is_unique or allow_unique) then
				if core.proto_reqs_met( i, reqs )
					and ( not i.req_tag or ( reqs and ( reqs.tags == i.req_tag
						or ( type( reqs.tags ) == "table" and reqs.tags[ i.req_tag ] ) ) ) )
					and ( ( not greqs ) or core.proto_reqs_met( i, greqs ) ) then
					if (not i.is_unique or not player.__props.items_found[i.id]) then
						local weight = core.proto_weight( i, weights ) 
						if weight > 0 then
							if gweights then
								weight = weight * core.proto_weight( i, gweights )
							end
							if weight > 0 then
								list:add( i, weight )
							end
						end
					end
				end
			end
		end
	end
	return list
end

function level:flood_monsters( params )
	if not params.danger and not params.amount then 
		error("level:flood_monsters expects at least danger or count!")
	end
	local flags   = params.flags  or { EF_NOBEINGS, EF_NOBLOCK, EF_NOHARM, EF_NOITEMS, EF_NOSPAWN }
	local dtotal  = params.danger or 100000000
	local count   = params.amount or 100000000 
	local reqs    = params.reqs
	local exclude = params.exclude
	local safe    = params.safe or 0
	if params.no_groups then 
		reqs = reqs or {}
		reqs.is_group = false
	end
	local list
	if params.list then
		list = weight_table.new()
		for k,v in pairs( params.list ) do
			if type(k) == "string" then
				list:add( beings[k], v )
			else
				list:add( beings[v] )
			end
		end
	else
		list = self:get_being_table( params.level, params.weights, reqs, params.diffmod )
	end

	while (dtotal > 0) and (count > 0) do
		local bp    = list:roll()
		local where = self:pick_empty_coord{
			flags   = flags,
			area    = params.area,
			exclude = exclude,
			safe    = safe,
		}
		if not where then 
			core.warning("level:flood_monsters - no empty space found!")
			break
		end
		if not bp then 
			core.warning("level:flood_monsters - no fitting enemy found for given reqs!")
			break
		end
		if bp.is_group then
			local leader
			for _,group in ipairs(bp.beings) do
				local count = core.resolve_range(group.amount or 1)
				for i=1,count do
					local b = self:drop_being( group.being, where )
					dtotal = dtotal - beings[group.being].danger
					count  = count - 1
					if b then 
						b:add_property( "GROUPED" )
						if not leader then 
							leader = b	
						else
							b:add_property( "LEADER", leader.uid )
						end
					end
				end
			end
		else
			self:drop_being( bp.id, where )
			dtotal = dtotal - beings[bp.id].danger
			count  = count - 1
		end
	end
end


function level:flood_monster( params )
	if not params.id or (not params.danger and not params.amount) then 
		error("level:flood_monster expects at least id and danger or count!")
	end
	local id     = params.id
	local flags  = params.flags  or { EF_NOBEINGS, EF_NOBLOCK, EF_NOHARM, EF_NOITEMS, EF_NOSPAWN }
	local dtotal = params.danger or 100000000
	local count  = params.amount or 100000000 
	local safe   = params.safe or 0
	while (dtotal > 0) and (count > 0) do
		local where = self:pick_empty_coord{
			flags   = flags,
			area    = params.area,
			safe    = safe,
		}
		local being = self:drop_being( id, where )
		if not being then return end
		dtotal = dtotal - beings[id].danger
		count  = count - 1
	end
end

function level:flood_items( params )
	params = params or {}
	local amount  = params.amount or params
	local list    = self:get_item_table( params.level or level.danger_level, params.weights, params.reqs )

	while amount > 0 do
		local id = self:roll_item_list( list )
		if id then
			local where = level:random_empty_coord{ EF_NOITEMS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }
			self:drop_ammo( id, where )
			amount = amount - 1
		end
	end
end

function level:roll_being( params )
	local reqs   = params.reqs or {}
	reqs.is_group = false
	local list
	if params.list then
		list = weight_table.new()
		for k,v in pairs( params.list ) do
			if type(k) == "string" then
				list:add( beings[k], v )
			else
				list:add( beings[v] )
			end
		end
	else
		list = self:get_being_table( params.level, params.weights, reqs, params.diffmod )
	end
	return list:roll().id
end

function level:roll_item_list( list )
	if list:size() == 0 then return nil end
	local limit = 100
	repeat
		local ip    = list:roll()
		if ip.is_unique then
			if not self:get_property( "unique_item", false ) then
				self:add_property( "unique_item", true )
				return ip.id
			end
		else
			return ip.id
		end
		limit = limit - 1
	until limit <= 0
	core.warning("roll_item_list: only unique items left!")
	return nil	
end


function level:roll_item( params )
	params = params or {}
	local reqs    = params.reqs
	local weights = params.weights
	if params.type then
		reqs = reqs or {}
		reqs.type = params.type
	end
	if params.unique_mod or params.special_mod or params.exotic_mod then
		weights = weights or {}
		weights[ IF_UNIQUE ]  = params.unique_mod
		weights[ IF_EXOTIC ]  = params.exotic_mod
		weights.is_special    = params.special_mod
	end
	return self:roll_item_list( self:get_item_table( params.level, weights, reqs ) )
end

function level:roll_items( params )
	local params = params or {}
	params.weights = params.weights or {}
	local result = {}
	local count  = params.count or 1
	for i=1,count do
		local id = self:roll_item( params )
		if id then
			params.weights[ id ] = 0
			table.insert( result, id )
		end
	end
	return result
end


function level:summon(t,opt)
	local count  = 1
	local where  = nil
	local cid    = nil
	local bid    = nil
	local empty  = { EF_NOBEINGS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }
	local safe   = 0
	local effect = nil
	if type(t) == "string" then 
		bid = t
		count = opt or 1
	elseif type(t) == "table" then 
		bid    = t.id or t[1]
		count  = t.count or t[2] or 1
		cid    = t.cell
		if cid then empty = { EF_NOBEINGS, EF_NOBLOCK } end
		where  = t.area
		empty  = t.empty or empty
		safe   = t.safe or 0
		effect = t.effect or nil
	else
		error( "Bad argument #1 passed to summon!" )
	end
	if not bid then 
		error( "Being id not defined for summon!" )
	end
	if count <= 0 then return nil end
	local last_being = nil
	for i=1,count or 1 do
		local c = self:pick_empty_coord{
			flags   = empty,
			area    = where,
			cell    = cid,
			safe    = safe,
		}
		if c then
			last_being = self:drop_being( bid, c )
			if effect and last_being then
				level:explosion( c, effect )
			end
		end
	end
	return last_being
end

-- Whether a fluid or other floor cell may be spilled at c, e.g. by an
-- explosion's OnAreaDamage.
function level:can_spill( c )
	return self:is_empty( c, { EF_NOITEMS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM } )
end

-- Drops a new item, applying the difficulty ammo multiplier if it is ammo
-- (see item.new_ammo). Without a position nothing is created.
function level:drop_ammo( id, pos, nohazard, anim )
	if pos == nil then return end
	return self:drop_item( item.new_ammo( id ), pos, nohazard, anim )
end

-- Overrides LuaMapNode API!
function level:drop(iid,count)
	if type(iid) == "string" then iid = items[iid].nid end
	local last_item = nil
	for i=1,count or 1 do
		last_item = self:drop_ammo(iid,level:random_empty_coord{ EF_NOITEMS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }, true, true )
	end
	return last_item
end

local function area_drop( self, drop, where, iid, count, appear )
	local last_item = nil
	for i=1,count or 1 do
		local pos = level:random_empty_coord( { EF_NOITEMS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }, where )
		if not pos then break end
		last_item = drop( self, iid, pos, true, appear or false )
	end
	return last_item
end

function level:area_drop( where, iid, count, appear )
	return area_drop( self, self.drop_item, where, iid, count, appear )
end

function level:area_drop_ammo( where, iid, count, appear )
	return area_drop( self, self.drop_ammo, where, iid, count, appear )
end

function level:drop_item_ext( item, c )
	local id = item
	if type(id) == "table" then
		if #id == 0 then
			return nil
		end
		if #id > 1 then
			id = id[math.random(#id)]
		else
			id = id[1]
		end
		if id == "" then
			return nil
		end
	end
	if type(id) == "string" then
		assert( items[id], "item "..id.." not defined!" ) 
		id = items[id].nid
	end
	local new_item = self:drop_ammo(id,c)
	if type(item) == "table" then
		for k,v in pairs(item) do
			if type(k) == "string" then
				new_item[k] = v
			end
		end
	end
	return new_item
end

function level:drop_being_ext( being, c )
	local id = being
	if type(id) == "table" then
		if #id == 0 then
			return nil
		end
		if #id > 1 then
			id = id[math.random(#id)]
		else
			id = id[1]
		end
		if id == "" then
			return nil
		end
	end
	if type(id) == "string" then id = beings[id].nid end
	local new_being = self:drop_being(id,c)
	if type(being) == "table" then
		for k,v in pairs(being) do
			if type(k) == "string" then
				new_being[k] = v
			end
		end
	end
	return new_being
end

function level:try_destroy_item( coord )
	local item = self:get_item( coord )
	if item and not item.flags[ IF_UNIQUE ] and not item.flags[ IF_NODESTROY ] then item:destroy() end
end

function level:is_corpse( c )
	local cell = cells[ self.map[ c ] ]
	return cell.flags[ CF_CORPSE ]
end

function level:push_feature( who, what, c, target, quiet, stupid )
	local item_id = what.id
	local name    = what.name
	if not self:get_area():contains(target) then
		if not quiet then ui.msg( "It doesn't seem to move there." ) end
		self:play_sound( item_id .. ".movefail", c )
		return false
	end
	local target_cell_id = self.map[target]
	local target_cell    = cells[target_cell_id]
	if target_cell.flags[CF_HAZARD] then
		if stupid and not quiet then ui.msg( "Oh my, how stupid!" ) end
		self:play_sound( item_id .. ".move", c )
		level:damage_tile( c, 1000, DAMAGE_PLASMA )
		who.scount = who.scount - 1000
		return true
	end
	if target_cell.flags[CF_STAIRS] or target_cell.flags[CF_LIQUID]  then
		if not quiet then ui.msg( "It doesn't seem to move there." ) end
		self:play_sound( item_id .. ".movefail", c )
		return false
	end
	local item = level:get_item( target )
	if ( not level:is_empty( target, { EF_NOBLOCK, EF_NOBEINGS } ) ) or 
	( item and ( item.itype == ITEMTYPE_LEVER or item.itype == ITEMTYPE_TELE or item.itype == ITEMTYPE_FEATURE ) ) then
		if not quiet then ui.msg( "Something's blocking the "..name.."." ) end
		self:play_sound( item_id .. ".movefail", c )
		return false
	end
	self:play_sound( item_id .. ".move", c )
	if not quiet then ui.msg( "You push the "..name.."." ) end
	level:push_item( who, what, c, target )
	return true
end

function level:beings()
	return self:children("being")
end

function level:items()
	return self:children("item")
end

-- Marks every cell that blocks movement or cannot change ( CELLSET_STRUCTURE:
-- walls, doors, stairs and the like ) as explored.
function level:reveal_structure()
	for c in self:coords( generator.cell_lists[ CELLSET_STRUCTURE ] ) do
		self:set_light_flag( c, LFEXPLORED, true )
	end
end

function level:reveal_powerups()
	for item in self:items() do
		if item.itype == ITEMTYPE_POWER then
			item.flags[ IF_REVEALED ] = true
		end
	end
end

function level:beings_in_range( position, range )
	return self:children_in_range( position, range, ENTITY_BEING )
end

function level:items_in_range( position, range )
	return self:children_in_range( position, range, ENTITY_ITEM )
end

function level:drop_items( what )
	for i in what:children("item") do
		if i.itype == ITEMTYPE_RANGED and (not i.flags[ IF_NOUNLOAD ]) then
			local ammo = i.ammo
			i.ammo = 0
			local ia = self:drop_item( items[ i.ammoid ].id, what.position, true, true )
			ia.amount = ammo
		end
		self:drop_item( i, what.position, true, true )
	end
end

function level:drop_carried_ammo( what )
	for i in what:children("item") do
		if i.itype == ITEMTYPE_AMMO then
			self:drop_item( i, what.position, true, true )
		end
	end
end

-- TODO: this depends on player having a proper propety registered!
level.data = setmetatable({}, {
	__newindex = function (_, k,v)
		local l = player.level_data[level.id]
		if not l then 
			player.level_data[level.id] = {}
			l = player.level_data[level.id]
		end
		l[k] = v
	end,
	__index = function (_, k)
		local l = player.level_data[level.id]
		if not l then 
			player.level_data[level.id] = {}
			l = player.level_data[level.id]
		end
		return l[k]
	end,
})

table.merge( level, game_object )
setmetatable( level, getmetatable(game_object) )
