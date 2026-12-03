CELLSET_WALLS     = 1
CELLSET_FLOORS    = 2
CELLSET_DOORS     = 4
CELLSET_FLUIDS    = 5
CELLSET_PASSABLE  = 6
CELLSET_STRUCTURE = 7

generator.styles = {}
generator.cell_sets = {}
generator.cell_lists = {}

function generator.cell_set( list )
	local s = {}
	for _,v in ipairs( list ) do
		s[cells[v].nid] = true
	end
	return s
end

function generator.merge_cell_lists( list1, list2 )
	local s = {}
	for _,v in ipairs( list1 ) do
		table.insert( s, v )
	end
	for _,v in ipairs( list2 ) do
		table.insert( s, v )
	end
	return s
end

function generator.scatter(scatter_area,good,fill,count)
	if type(good) == "string" then good = cells[good].nid end
	if type(fill) == "string" then fill = cells[fill].nid end
	for _ = 1, count do
		local c = scatter_area:random_coord()
		if level:get_cell(c) == good then level:set_cell(c, fill) end
	end
end

function generator.scatter_item(scatter_area,good,item_id,count)
	if type(good) == "string" then good = cells[good].nid end
	for _ = 1, count do
		local c = level:random_empty_coord({ EF_NOITEMS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM, EF_NOLIQUID }, scatter_area )
		if level:get_cell(c) == good then
			level:drop_item( item_id, c )
		end
	end
end

function generator.scatter_cross(scatter_area,good,fill,count)
	if type(good) == "string" then good = cells[good].nid end
	if type(fill) == "string" then fill = cells[fill].nid end
	for _ = 1, count do
		local c = scatter_area:random_coord()
		if level:get_cell(c) == good and level:cross_around( c, good ) == 4 then 
			level:set_cell(c, fill)
		end
	end
end

function generator.scatter_cross_item(scatter_area,good,item_id,count)
	if type(good) == "string" then good = cells[good].nid end
	local test = function( c )
		return level:is_empty( c, { EF_NOBLOCK } )
	end

	local function drop( id )
		local attempts = 10 
		repeat
			local c = level:random_empty_coord( { EF_NOITEMS, EF_NOBEINGS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM, EF_NOLIQUID }, good, scatter_area )
			if c then
				if test( coord( c.x-1, c.y ) ) and test( coord( c.x+1, c.y ) ) and
					test( coord( c.x, c.y-1 ) ) and test( coord( c.x, c.y+1 ) ) then
					level:drop_item( id, c )
					return true
				end
			end	
			attempts = attempts - 1
		until attempts == 0
		return false
	end

	if type( item_id ) == "table" then
		for _,item in ipairs( item_id ) do
			count = core.resolve_range( item[2] or 1 )
			for i = 1, count do
				drop( item[1] )
			end
		end
	else
		count = core.resolve_range( count or 1 )
		for _ = 1, count do
			drop( item_id )
		end
	end
end

function generator.transform_style( from, to, fstyle, tstyle, ar )
	for c in level:coords( from, ar ) do
		if level:get_raw_style( c ) == fstyle then
			level.map[ c ] = to
			if tstyle then
				level:set_raw_style( c, tstyle )
			end
		end
	end
end

function generator.transform_to_object( from, object, ar, floor )
	local floor = floor or generator.styles[ level.style ].floor
	for c in level:coords( from, ar ) do
		level.map[ c ] = floor
		level:drop_item_ext( object, c )
	end
end

function generator.scatter_blood(scatter_area,good,count)
	if type(good) == "string" then good = cells[good].nid end
	for c = 1, count do
		local c = scatter_area:random_coord()
		if not good or level:get_cell(c) == good then level:add_blood( c, ui.visual_random(3) ) end
	end
end

function generator.roll_pair( list )
	if #list < 2 then return list[1] end
	local roll1 = math.random( #list )
	local roll2
	repeat 
		roll2 = math.random( #list )
	until roll2 ~= roll1
	return list[roll1], list[roll2]
end

function generator.place_dungen_tile( code, tile_object, tile_pos )
	local tile_area   = tile_object:get_area()
	for c in tile_area() do
		local char       = string.char( tile_object:get_ascii(c) )
		local tile_entry = code[ char ]
		assert( tile_entry, "Character in map not defined -> "..char)
		if type(tile_entry) ~= "number" then
			local p = tile_pos + c - coord.UNIT
			if tile_entry.prefill then
				level:set_cell( p, tile_entry.prefill )
			end
			if tile_entry.raw_style then
				level:set_raw_style( p, tile_entry.raw_style )
			end
			if tile_entry.style then
				level:set_raw_style( p, generator.styles[ tile_entry.style ].style )
			end
		end
	end

	generator.tile_place( level, tile_pos, tile_object )

	for c in tile_area() do
		local char       = string.char( tile_object:get_ascii(c) )
		local tile_entry = code[ char ]
		if type(tile_entry) ~= "number" then
			local p = tile_pos + c - coord.UNIT
			if tile_entry.precell then
				level:set_cell( p, tile_entry.precell )
				level:set_cell( p, tile_entry[1] )
			end
			if type(tile_entry) == "table" and #tile_entry > 1 then
				level:set_cell( p, table.random_pick( tile_entry ) )
			end
			if tile_entry.being then 
				local b = level:drop_being_ext( tile_entry.being, p )
				if b and tile_entry.armor then
					b.eq.armor = tile_entry.armor
				end
			end
			if tile_entry.item  then 
				local it = level:drop_item_ext( tile_entry.item, p )
				if it and tile_entry.add then
					it:add( item.new( tile_entry.add ) )
				end
			end
			if tile_entry.flags then
				for _, flag in ipairs(tile_entry.flags) do
					level:set_light_flag( p, flag, true )
				end
			end
			if tile_entry.blood then
				local blood = tile_entry.blood
				if type(blood) == "table" then
					blood = blood[1] + ui.visual_random(blood[2]-blood[1]+1) - 1
				end
				level:add_blood( p, blood )
			end
			if tile_entry.deco then
				level:set_raw_deco( p, tile_entry.deco )
			end
		end
	end
end

function generator.create_translation( code )
	local translation = {}
	for k,v in pairs(code) do
		local value = v
		if type(value) == "table"  then value = value[1] end
		if type(value) == "string" then
				if value == "FLOOR" then value = generator.styles[ level.style ].floor
			elseif value == "WALL"  then value = generator.styles[ level.style ].wall
			elseif value == "DOOR"  then value = generator.styles[ level.style ].door
			else
				assert( cells[value], "No such cell '"..value.."' in translation!" )
				value = cells[value].nid
			end
			translation[k] = value
		end
	end
	return translation
end

function generator.place_tile( code, tile, x, y )
	local translation = generator.create_translation( code )
	local tile_pos  = coord( x, y )
	local tile_object = generator.tile_new( level, tile, translation, true )
	generator.place_dungen_tile( code, tile_object, tile_pos )
end

function generator.place_symmetry_quad( tile, trans )
	local translation = generator.create_translation( trans )
	local tile_object = generator.tile_new( level, tile, translation, true )
	local tile_size   = tile_object:get_size_coord()
	generator.place_dungen_tile( trans, tile_object, coord( 2, 2 ) )
	tile_object:flip_x()
	generator.place_dungen_tile( trans, tile_object, coord( 78 - tile_size.x , 2 ) )
	tile_object:flip_y()
	generator.place_dungen_tile( trans, tile_object, coord( 78 - tile_size.x , 20 - tile_size.y ) )
	tile_object:flip_x()
	generator.place_dungen_tile( trans, tile_object, coord( 2 , 20 - tile_size.y ) )
end

function generator.place_proto_map( where, proto_map, proto_key, code )
	local trans = generator.create_translation( code )
	local proto = generator.tile_new( level, proto_map, {}, true )
	local pdim  = proto:get_size_coord()
	local tpos  = where:clone()
	for py = 1, pdim.y do
		tpos.x = where.x
		local mdim
		for px = 1, pdim.x do
			local map  = proto_key[ string.char( proto:get_ascii( coord(px,py) ) ) ]
			assert( map, "Key has no map!" )
			if type(map) == "table" then
				map = table.random_pick(map)
			end
			local mobj = generator.tile_new( level, map, trans, true )
			mdim = mobj:get_size_coord()
			generator.place_dungen_tile( code, mobj, where + tpos )
			tpos.x = tpos.x + mdim.x
		end
		tpos.y = tpos.y + mdim.y
	end
end


function generator.scatter_put(scatter_area,code,tile,good,count)
	if type(good) == "string" then good = cells[good].nid end

	local translation = generator.create_translation( code )
	local tile_object = generator.tile_new( level, tile, translation, true )
	local tile_size   = tile_object:get_size_coord()
	local tries       = 10000

	repeat
		local c = scatter_area:random_coord()

		if level:scan( area( c, c + tile_size - coord.UNIT ),good ) then
			generator.place_dungen_tile(code,tile_object,c)
			count = count - 1
		end
		tries = tries - 1
	until count == 0 or tries == 0
end

function generator.scatter_tiles( settings, amount )
	assert( settings and #settings > 0, "no tiles for scatter_tiles!" )
	amount = core.resolve_range( amount or settings.amount or 1 )
	if amount <= 0 then return end
	local style = generator.styles[ level.style ]
	local floor_cell = settings.floor_cell or style.floor
	local translation = {
		["X"] = 0,
		["#"] = style.wall,
		["."] = style.floor,
		["+"] = style.door,
	}
	for k,v in pairs( settings.trans or {} ) do translation[k] = v end
	local pure_translation = generator.create_translation( translation )

	local tiles = {}
	for _,block in ipairs( settings ) do
		tiles[ #tiles + 1 ] = generator.tile_new( level, block, pure_translation, true )
	end

	local inner_area = level:get_area():shrinked()
	while amount > 0 and #tiles > 0 do
		local index = math.random( #tiles )
		local tile = tiles[ index ]
		if not settings.no_flip then
			tile:flip_random()
		end
		local tile_size = tile:get_size_coord()
		local placed = false
		for i = 1, 100 do
			local c = inner_area:random_coord()
			if level:scan( area( c, c + tile_size - coord.UNIT ), floor_cell ) then
				generator.place_dungen_tile( translation, tile, c )
				amount = amount - 1
				placed = true
				break
			end
		end
		if not placed then
			table.remove( tiles, index )
		end
	end
end

function generator.safe_empty_coord( a )
	local result = level:random_empty_coord({ EF_NOBEINGS, EF_NOITEMS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN, EF_NOLIQUID, EF_NOSAFE }, a )
	if not result then
		result = level:random_empty_coord({ EF_NOBEINGS, EF_NOITEMS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN, EF_NOLIQUID }, a )
	end
	if not result then
		result = level:random_empty_coord({ EF_NOBEINGS, EF_NOITEMS, EF_NOBLOCK, EF_NOSPAWN }, a )
	end
	if not result and a then 
		return generator.safe_empty_coord()
	end
	return result
end

function generator.standard_empty_coord( param1, param2 )
	return level:random_empty_coord( { EF_NOBEINGS, EF_NOITEMS, EF_NOSTAIRS, EF_NOBLOCK, EF_NOHARM, EF_NOSPAWN }, param1, param2 )
end

function generator.set_permanence( ar, val, tile )
	if type(val) ~= "boolean" then val = true end
	if tile then
		tile = cells[ tile ].nid
		for c in level:coords( tile, ar ) do
			level:set_light_flag( c, LFPERMANENT, val )
		end
	else
		for c in level:coords( generator.cell_lists[ CELLSET_WALLS ], ar ) do
			level:set_light_flag( c, LFPERMANENT, val )
		end
	end
end

function generator.drunkard_walks( amount, steps, cell, ignore, break_on_edge, drunk_area )
	core.log("generator.drunkard_walks("..amount..","..steps..","..cell.."...)")
	if amount <= 0 then return end
	drunk_area = drunk_area or level:get_area():shrinked()
	for i=1,amount do
		generator.run_drunkard_walk( level, drunk_area, drunk_area:random_coord(), steps, cell, ignore, break_on_edge )
	end
end

function generator.contd_drunkard_walks( amount, steps, cell, edges1, edges2, ignore, break_on_edge, drunk_area )
	core.log("generator.contd_drunkard_walks("..amount..","..steps..","..cell.."...)")
	if amount <= 0 then return end
	drunk_area = drunk_area or level:get_area():shrinked()
	local c
	for i=1,amount do
		repeat
			c = drunk_area:random_coord()
		until level:cross_around( c, edges1 ) > 0 and
		level:cross_around( c, edges2 ) > 0
		generator.run_drunkard_walk( level, drunk_area, c, steps, cell, ignore, break_on_edge )
	end
end

function generator.maze_dungeon( floor_cell, wall_cell, granularity, tries, minl, maxl, maze_area )
	core.log("generator.maze_dungeon()")
	if type(floor_cell) == "string" then floor_cell = cells[floor_cell].nid end
	maze_area = maze_area or level:get_area()
	local rx = math.floor( ( maze_area.b.x - maze_area.a.x ) / granularity )
	local ry = math.floor( ( maze_area.b.y - maze_area.a.y ) / granularity )
	local rl = math.floor( ( maxl - minl ) / granularity + 1 )
	for i=1,tries do
		local c = coord(
			granularity * math.random( rx ) + maze_area.a.x,
			granularity * math.random( ry ) + maze_area.a.y
		)
		if level:get_cell( c ) == floor_cell and level:cross_around( c, floor_cell ) == 4 then
			local length = minl + granularity * ( math.random( rl ) - 1 )
			local step   = coord.CROSS[ math.random( 4 ) ]
			while maze_area:contains( c + step ) and level:get_cell( c + step ) == floor_cell and length > 0 do
				level:set_cell( c, wall_cell )
				c = c + step
				length = length - 1
			end
			level:set_cell( c, wall_cell )
		end
	end
end

function generator.warehouse_fill( wall_cell, fill_area, boxsize, amount, special_chance, special_fill )
	local floor_cell   = generator.styles[ level.style ].floor

	boxsize = boxsize or 2
	amount  = amount or 50
	local dim = coord( boxsize+2, boxsize+2 )
	for i = 1, amount do
		local ar = fill_area:random_subarea( dim )
		if level:scan( ar, floor_cell ) then
			ar:shrink(1)
			local fill_cell = wall_cell
			if special_chance and special_fill and boxsize < 4 then
				local dim = ar:dim()
				local roll = math.random(math.max(100 * (boxsize-1),100))
				if roll <= special_chance then fill_cell = special_fill end
			end
			if type(fill_cell) == "table" then fill_cell = table.random_pick( fill_cell ) end
			level:fill( fill_cell, ar )
		end
	end
end

-- Rooms of floor_tile ( a cell or a list of cells ) in ar, as areas including
-- their frame, in row order ( see read_rooms on the map for the rules ),
-- shrinked by shrink if given. Frames smaller than min_room ( default 5x5 )
-- are dropped. JH's generator.read_rooms, on the current level.
function generator.read_rooms( ar, floor_tile, shrink, min_room )
	local rooms = generator.read_room_frames( level, floor_tile, ar, min_room or coord( 5, 5 ) )
	if shrink then
		for i,room in ipairs( rooms ) do
			rooms[i] = room:shrinked( shrink )
		end
	end
	return rooms
end

function generator.add_room( list, room )
	local r = room:clone()
	local rm = {}
	rm.used  = false
	rm.dims  = r:dim()
	rm.size  = rm.dims.x * rm.dims.y
	rm.area  = r
	table.insert( list, rm )
end

-- Room list of a tiled level: rooms framed by walls and doors ( floors and
-- fluids are room cells ), including frames on the map edge. Frames enclosing
-- walls ( corridor space around room blocks ) are dropped.
function generator.create_room_list( list )
	core.log("generator.create_room_list()")
	local room_cells = generator.merge_cell_lists( generator.cell_lists[ CELLSET_FLOORS ], generator.cell_lists[ CELLSET_FLUIDS ] )
	local walls      = generator.cell_lists[ CELLSET_WALLS ]
	local list       = list or {}
	for _,room in ipairs( generator.read_rooms( level:get_area():expanded( 1 ), room_cells, nil, coord( 0, 0 ) ) ) do
		if not level:find_coord( walls, room:shrinked() ) then
			generator.add_room( list, room )
		end
	end
	return list
end

function generator.get_room( room_list, min_size, max_x, max_y, max_area, class )
	core.log("generator.get_room()")
	local class = class or "any"
	local marea = max_area or 10000
	local choice_list = {}
	for _,rm in ipairs( room_list ) do
		local r = rm.area
		if not rm.used then
			if rm.dims.x >= min_size and rm.dims.y >= min_size and
				rm.dims.x <= max_x and rm.dims.y <= max_y and rm.size <= marea then
				table.insert( choice_list, rm )
			end
		end
	end
	return table.random_pick( choice_list )
end

-- Sets the edge cells of a ( default: the map ) to wall_tile, except cells
-- whose nid is a key of skip. JH's generator.fill_edges, on the current
-- level.
function generator.fill_edges( wall_tile, a, skip )
	local full = a or level:get_area()
	for c in full:edges() do
		if not skip or not skip[ level:get_cell( c ) ] then
			level:set_cell( c, wall_tile )
		end
	end
end

function generator.handle_rooms( room_list, settings )
	core.log("generator.handle_rooms()")
	local settings   = settings or {}
	local count      = settings.count or 1
	if count < 1 or #(room_list) == 0 then return end
	local reqs       = settings.reqs
	local weights    = settings.weights or {}
	local choice = weight_table.new()
	for _,r in ipairs(rooms) do
		if core.tag_reqs_met( r, reqs ) then
			local weight = core.proto_weight( r, weights )
			if weight > 0 then
				choice:add( r, weight )
			end
		end
	end
	if choice:size() == 0 then 
		core.log("generator.handle_rooms() > no rooms available for generation")
		return
	end

	for i = 1,count do
		local room      = choice:roll()
		local room_meta = generator.get_room( room_list, room.min_size, room.max_size_x, room.max_size_y, room.max_area )
		if room_meta then
			core.log("generator.handle_rooms() > setting up room : "..room.id.." area = "..tostring(room_meta.area) )
			if room.setup( room_meta.area, room_meta, room_list ) then
				room_meta.used = true
			end
		end
	end
end

function generator.roll_event( weights )
	core.log("generator.roll_event()")

	local lvl = level.danger_level
	local choice = weight_table.new()
	for _,p in ipairs(perks) do
		if p.tags and p.tags.event then
			local min_lev  = p.min_lev or 0
			local min_diff = p.min_diff or 0
			if lvl >= min_lev and DIFFICULTY >= min_diff then
				local weight = p.weight or 1
				if type( weights ) == "table" then
					weight = core.proto_weight( p, weights )
				end
				choice:add( p, weight )
			end
		end
	end
	if choice:size() == 0 then return end
	local perk = choice:roll()

	core.log("generator.roll_event() > adding event perk : "..perk.id)
	level:add_perk( perk.id )
end

function generator.reset()
	core.log("generator.reset()")
	level.data.event = {}
	ui.clear_feel()
	level:set_generator_style( level.style )
	level:fill( generator.styles[ level.style ].floor )
	level:fill_edges( generator.styles[ level.style ].wall )
end

-- God-mode level regeneration. Reruns generator.last, which each module's
-- generator.run must record on success.
function generator.regenerate( reveal )
	core.log("generator.regenerate()")
	if generator.last then
		game.reset_level()
		generator.run( generator.last )
		if reveal then
			level:reveal_structure()
			level.flags[ LF_BEINGSVISIBLE ] = true
			level.flags[ LF_ITEMSVISIBLE  ] = not level.flags[ LF_ITEMSVISIBLE  ]
		end
		game.post_regenerate()
	else
		core.log("generator.regenerate() > no last generator to run.")
	end
end

function generator.place_player()
	core.log("generator.place_player()")
	local safe_zone = 3
	if DIFFICULTY <= DIFF_EASY then
		safe_zone = 7
	elseif DIFFICULTY <= DIFF_MEDIUM then
		safe_zone = 6
	elseif DIFFICULTY <= DIFF_HARD then
		safe_zone = 4
	end

	local pos
	local attempts = 12
	repeat
		pos = generator.safe_empty_coord()
		attempts = attempts - 1
		if attempts % 3 == 0 then
			safe_zone = safe_zone - 1
		end
		local safe = true
		for b in level:beings_in_range( pos, safe_zone ) do
			safe = false
			break
		end
	until safe or attempts == 0 or safe_zone < 2
	level:drop_being( player, pos )
	return pos
end

function generator.generate_stairs( stairs_id )
	core.log("generator.generate_stairs()")
	local pos = generator.standard_empty_coord()
	level:set_cell( pos, stairs_id )
	return pos
end

function generator.generate_special_stairs( stairs_id, feelings )
	core.log("generator.generate_special_stairs()")
	local pos = generator.generate_stairs( stairs_id )
	if feelings then
		if type(feelings) == "string" then feelings = { feelings } end
		ui.msg_feel( table.random_pick( feelings ) )
	end
	return pos
end

-- Returns false if generation failed and the level should be regenerated.
function generator.generate_tiled_level( settings )
	core.log("generator.generate_tiled_level()")
	local settings     = settings or {}
	local wall_cell    = settings.wall_cell  or cells[generator.styles[ level.style ].wall].nid
	local door_cell    = settings.door_cell  or cells[generator.styles[ level.style ].door].nid
	local floor_cell   = settings.floor_cell or cells[generator.styles[ level.style ].floor].nid
	wall_cell = cells[wall_cell].nid
	door_cell = cells[door_cell].nid
	level:fill( wall_cell )
	local larea = area( 1, 1, MAXX, MAXY )
	local result = { area = larea:shrinked(1) }
	local border = settings.border 
	if border then
		level:fill( floor_cell, larea:shrinked(1) )
		result.area = larea:shrinked(border + 2)
		level:fill( wall_cell, result.area )
	end
	local corridor = settings.corridor or 2
	if corridor == 0 then
		-- no corridors: split the whole area directly into rooms
		core.log("generator.generate_tiled_level() - direct split" )
		level:fill( wall_cell, result.area:expanded(1) )
		level:fill( floor_cell, result.area )
		generator.bsp( level, result.area:expanded(1), {
			subdiv = settings.subdiv or 5,
			grid   = settings.grid,
			gmin   = settings.gmin,
		} )
	else
		local rbsp_settings = {
			subdiv     = settings.subdiv or 5,
			grid       = settings.grid or coord( 4,4 ),
			gmin       = settings.gmin or coord( 2,2 ),
			corridor   = corridor,
			room_min   = settings.room_min or coord( 4, 4 ),
			-- rbsp gets the area expanded to the map edge; keep lines inside it as JH does
			limit_area = result.area:shrinked( 1 ),
		}
		local rooms = generator.rbsp( level, result.area:expanded(1), rbsp_settings )

		level:fill( floor_cell, result.area )

		local rec_settings = settings.rec_settings or {
			subdiv = 1,
			return_all = true,
			rec_single = 8,
			rec_min = coord( 5, 5 )
		}
		-- untrimmed corridors only connect through the rooms bordering them
		rec_settings.door_sides = settings.trim == false
		if settings.trim ~= false then
			for _,r in ipairs( rooms ) do
				if r.a.y == 1 and r.b.y == MAXY then
					local roll = math.random(3)
					if roll == 2 then
						r.a = coord( r.a.x, r.a.y + corridor + 1 )
					elseif roll == 3 then
						r.b = coord( r.b.x, r.b.y - corridor - 1 )
					else
						r.a = coord( r.a.x, r.a.y + corridor + 1 )
						r.b = coord( r.b.x, r.b.y - corridor - 1 )
					end
				end
			end
		end

		if settings.fluid and corridor > 1 then
			core.log("generator.generate_tiled_level() - processing fluid" )
			for _,r in ipairs( rooms ) do
				level:fill( wall_cell, r )
			end
			if settings.ring_clear then
				generator.ring_clear( result.area, 25, coord( corridor, corridor ), false, nil, true )
			end
			core.log("generator.generate_tiled_level() - fluid placement" )
			local fluid_cell = cells[settings.fluid].nid
			generator.transform_around( level, { floor_cell }, fluid_cell, { floor_cell, fluid_cell }, 8, 8, larea:shrinked( 2 ) )

			if settings.bridge then
				core.log("generator.generate_tiled_level() - bridge placement" )
				for c in level:coords( fluid_cell, larea:shrinked( 2 ) ) do
					if level:cross_around( c, fluid_cell ) == 2 and level:around( c, { floor_cell, settings.bridge } ) == 6 then
						if math.random(10) == 1 then
							level:set_cell( c, settings.bridge )
						end
					end
				end
			end

			for _,r in ipairs( rooms ) do
				level:fill( floor_cell, r )
			end
		end

		core.log("generator.generate_tiled_level() - recursive split" )
		local split_rooms
		local rec_rooms
		rec_rooms, split_rooms = generator.bsp_recursive( level, rooms, rec_settings )
		if not rec_rooms then return false end

--[[
		rooms = {}
		local small_rooms = {}
		for _,r in ipairs( rec_rooms ) do
			local d = r:dim()
			if d.x < 7 or d.y < 7 then
				table.insert( small_rooms, r )
			else
				table.insert( rooms, r )
			end
		end
--]]

		if settings.ring_clear and corridor > 1 and not settings.fluid then
			generator.ring_clear( result.area, 25, coord( corridor, corridor ), false, nil, true )
		end
	end

	if settings.extra_doors then
		generator.place_extra_doors( settings.extra_doors, wall_cell, floor_cell, door_cell )
	end

	generator.fill_edges( wall_cell )
	if settings.dead_ends ~= false then
		generator.fill_dead_ends()
	end
	generator.remove_needless_doors()
	return true
end

function generator.generate_archi_level( settings )
	core.log("generator.generate_archi_level()")
	assert( settings, "no settings for archi level!" )
	local data = nil
	local layout = settings.layout
	if settings.size then
		data = settings
	else
		assert( settings.data, "no data for archi level!" )
		if settings.data.size then
			data = settings.data
		else
			data = table.random_pick( settings.data )
			assert( data.size, "malformed data for archi level!" )
		end
	end

	layout = layout or data.layout
	if type( layout ) == "table" then
		layout = table.random_pick( layout )
	end
	if layout then
		layout = string.gsub( layout, "%s+", "" )
	end

	local wall_cell    = generator.styles[ level.style ].wall
	local translation = {
		["X"] = 0,
		["#"] = wall_cell,
		["."] = generator.styles[ level.style ].floor,
		["+"] = generator.styles[ level.style ].door,
	}

	local blocks  = data.blocks
	local bsize   = data.size
	local shift   = data.shift
	local no_overlap = data.no_overlap or false
	local step    = no_overlap and bsize or (bsize - coord.UNIT)
	if not blocks then
		if no_overlap then
			blocks = coord( math.floor( MAXX / bsize.x ), math.floor( MAXY / bsize.y ) )
		else
			blocks = coord( math.floor( (MAXX-1) / (bsize.x-1) ), math.floor( (MAXY-1) / (bsize.y-1) ) )
		end
	end
	local final_offset = (blocks - coord.UNIT) * step + bsize - coord.UNIT
	if not shift then
		shift = coord( MAXX, MAXY ) - final_offset
		shift.x = math.max( 1, math.floor( shift.x / 2 ) )
		shift.y = math.max( 1, math.floor( shift.y / 2 ) )
	end
	core.log( "blocks: "..blocks.x.."x"..blocks.y.." size: "..bsize.x.."x"..bsize.y.." shift: "..shift.x..","..shift.y )
	local result = area( shift, shift + final_offset )

	if not data.no_fill and not data.prefill then
		level:fill( wall_cell )
	end
	if data.prefill then
		level:fill( data.prefill, result )
	end

	if data.trans then
		for k,v in pairs( data.trans ) do translation[k] = v end
	end
	if settings.trans then
		for k,v in pairs( settings.trans ) do translation[k] = v end
	end
	local pure_translation = generator.create_translation( translation )

	for bx=1,blocks.x do
		for by=1,blocks.y do
			local index = nil
			if layout then
				index = bx + (by-1) * blocks.x
				index = string.sub( layout, index, index )
			end
			if index ~= "." then
				local block
				local stop_flip = data.stop_flip or false
				if index then
					block = table.random_pick( data[ index ] )
					if data[index].allow_flip then 
						stop_flip = not data[index].allow_flip
					end
				else
					block = table.random_pick( data )
				end
				local pos   = coord( (bx-1) * step.x + shift.x, (by-1) * step.y + shift.y )
				local tile  = generator.tile_new( level, block, pure_translation, true )
				if not stop_flip then
					tile:flip_random()
				end
				generator.place_dungen_tile( translation, tile, pos )
			end
		end
	end

	for c in level:coords( generator.styles[ level.style ].door ) do
		if level:cross_around( c, wall_cell ) > 2 then
			level:set_cell( c, wall_cell )
		end
	end

	if data.restore_edges then
		for c in result:edges() do 
            level:set_cell( c, data.restore_edges )
        end
	end

	if data.clear_dead_ends then
		generator.fill_dead_ends()
	end

	if not data.no_fill and ( not data.restore_edges )  then
		generator.fill_edges( wall_cell )
	end
	return result
end

function generator.destroy_cell( c )
	local cell = cells[ level.map[c] ]
	local dto  = cell.destroyto
	if dto ~= "" then
		level.map[c] = dto
	else
		level.map[c] = generator.styles[ level.style ].floor
	end
	level:set_light_flag( c, LFPERMANENT, false )
end

function generator.wallin_cell( c, cell_id )
	local cell = cells[ level.map[c] ]
	local target = level:get_being(c)
	if target then
		if target:is_player() then return false end
		target:kill()
	end
	local item = level:get_item(c)
	if item then item:destroy() end
	level.map[c] = cell_id
	level:set_light_flag( c, LFPERMANENT, true )
	return true
end

-- Fills dead ends ( floor or door cells with at least 3 neighbours that are
-- wall or in wall_list ) with wall ( default: the style's wall ), one layer
-- per pass, for at most max_depth passes ( omitted or negative: no limit ).
-- scan_area defaults to the map without its edge. JH's generator.fill_dead_ends
-- with DRL's open cells, on the current level.
function generator.fill_dead_ends( wall, scan_area, max_depth, wall_list )
	local style = generator.styles[ level.style ]
	wall = wall or style.wall
	local walls = { wall }
	for _,v in ipairs( wall_list or {} ) do table.insert( walls, v ) end
	if max_depth and max_depth < 0 then max_depth = nil end
	return generator.fill_dead_end_cells( level, { style.floor, style.door }, walls, wall, scan_area, max_depth )
end

-- Port of JH's ring_clear. Fills floor runs bounded by walls on scan lines
-- moving inward from each edge of a, up to count lines per edge, which removes
-- dead-end stubs of wide corridors at the edges. Only runs whose length is
-- within fill_range ( a number for the maximum, or a coord as min, max ) are
-- filled. Each edge stops at the first line with a candidate run that was not
-- filled, unless force is set. With safe, runs next to doors are kept.
function generator.ring_clear( a, count, fill_range, force, wall_id, safe )
	core.log("generator.ring_clear()")
	local style = generator.styles[ level.style ]
	local door  = cells[ style.door ].nid
	local wall  = cells[ wall_id or style.wall ].nid
	local walls      = generator.cell_sets[ CELLSET_WALLS ]
	local wall_list  = generator.cell_lists[ CELLSET_WALLS ]
	local floors     = generator.cell_sets[ CELLSET_FLOORS ]
	local floor_list = generator.cell_lists[ CELLSET_FLOORS ]
	if wall_id then
		walls     = { [wall] = true }
		wall_list = { wall }
	end

	local min_fill, max_fill = 0, 1000000
	if fill_range then
		if type( fill_range ) == "number" then
			max_fill = fill_range
		else
			min_fill = fill_range.x
			max_fill = fill_range.y
		end
	end

	-- returns false if the line had a candidate run but nothing was filled
	local function scan( line )
		local start   = line.a
		local stage   = 0
		local work    = false
		local attempt = false
		local cell    = level:get_cell( start )
		if floors[cell] or walls[cell] then
			stage = 1
		end
		for c in line:coords() do
			cell = level:get_cell( c )
			if stage == 0 then
				if walls[cell] then
					stage = 1
				end
			elseif stage == 1 then
				if floors[cell] then
					if safe and level:cross_around( c, door ) > 0 then
						stage = 0
					elseif level:around( c, wall_list ) > 3 then
						stage   = 2
						start   = c:clone()
						attempt = true
					else
						stage = 0
					end
				elseif not walls[cell] then
					stage = 0
				end
			elseif stage == 2 then
				if level:cross_around( c, floor_list ) == 4 then
					stage = 0
				elseif safe and floors[cell] and level:cross_around( c, door ) > 0 then
					stage = 0
				elseif walls[cell] then
					local run = area( start, c:clone() )
					local dim = math.max( run:dim().x, run:dim().y ) - 1
					if dim <= max_fill and dim >= min_fill then
						level:fill( wall, run )
					end
					stage = 1
					work  = true
				elseif not floors[cell] or
					( level:cross_around( c, wall_list ) + level:cross_around( c, floor_list ) + level:cross_around( c, door ) ~= 4 ) then
					stage = 0
				end
			end
		end
		return ( not attempt ) or work
	end

	local size = a:dim()
	local rows = math.min( count, size.y )
	local cols = math.min( count, size.x )
	for i = 0,rows-1 do
		local la = a:shrinked( coord( 0, i ) )
		if not scan( area( la.a, coord( la.b.x, la.a.y ) ) ) and not force then break end
	end
	for i = 0,rows-1 do
		local la = a:shrinked( coord( 0, i ) )
		if not scan( area( coord( la.a.x, la.b.y ), la.b ) ) and not force then break end
	end
	for i = 0,cols-1 do
		local la = a:shrinked( coord( i, 0 ) )
		if not scan( area( la.a, coord( la.a.x, la.b.y ) ) ) and not force then break end
	end
	for i = 0,cols-1 do
		local la = a:shrinked( coord( i, 0 ) )
		if not scan( area( coord( la.b.x, la.a.y ), la.b ) ) and not force then break end
	end
end

-- Adds up to count doors in straight walls with floor on both sides and no
-- door around, so tree-shaped layouts get some loops.
function generator.place_extra_doors( count, wall_cell, floor_cell, door_cell )
	core.log("generator.place_extra_doors()")
	local style = generator.styles[ level.style ]
	wall_cell  = wall_cell  or style.wall
	floor_cell = floor_cell or style.floor
	door_cell  = door_cell  or style.door
	for _ = 1, count do
		local c = generator.random_door_spot( level, { wall_cell }, { floor_cell }, { door_cell } )
		if not c then return end
		level:set_cell( c, door_cell )
	end
end

function generator.remove_needless_doors()
	core.log("generator.remove_needless_doors()")
	local floor = generator.styles[ level.style ].floor
	local wall  = generator.styles[ level.style ].wall
	local door  = generator.styles[ level.style ].door
	local walls = generator.cell_lists[ CELLSET_WALLS ]
	local did   = cells[ door ].nid

	local level_area = level:get_area()
	for c in level_area:edges() do
		if level:get_cell( c ) == did then
			level:set_cell( c, wall )
		end
	end

	for c in level:coords( door, level_area:shrinked() ) do
		local wcaround = level:cross_around( c, walls )
		if wcaround > 2 then
			level:set_cell( c, wall )
		elseif wcaround == 2 then
			if level:around( c, walls ) > 5 then 
				level:set_cell( c, floor )
			end
		end
	end
end

-- Places a copy of the item at c1 on c2, keeping its amount (for example
-- difficulty-scaled ammo).
function generator.mirror_item( c1, c2 )
	local item = level:get_item( c1 )
	if not item then return end
	local copy = level:drop_item( item.id, c2 )
	if copy then copy.amount = item.amount end
end

function generator.mirror_horizontally( y_value, x_start )
	core.log("generator.mirror_horizontally()")
	local x_start = x_start or 1
	for x = x_start, MAXX do
		for y = 1, y_value-1 do
			local c1 = coord( x, y )
			local c2 = coord( x, 2 * y_value - y )
			level:set_cell( c2, level:get_cell( c1 ) )
			generator.mirror_item( c1, c2 )
			level:copy_lflags( c1, c2 )
		end
	end
end

function generator.mirror_vertically( x_value, y_start )
	core.log("generator.mirror_vertically()")
	local y_start = y_start or 1
	for y = y_start, MAXY do
		for x = 1, x_value-1 do
			local c1 = coord( x, y )
			local c2 = coord( 2 * x_value - x, y )
			level:set_cell( c2, level:get_cell( c1 ) )
			generator.mirror_item( c1, c2 )
			level:copy_lflags( c1, c2 )
		end
	end
end

function generator.mirror_quad( pos )
	core.log("generator.mirror_quad()")
	generator.mirror_horizontally( pos.y )
	generator.mirror_vertically( pos.x )
end

function generator.horiz_river( settings )
	assert( settings )
	assert( settings.cell )
	local cell     = settings.cell 
	local rwidth   = settings.width or { 2, 4 }
	local bridge   = settings.bridge

	local bridges = {}
	local dbridges = {}
	local function bridge_ok( x, y )
		if not bridge then return false end
		local cell = level:get_cell( x, y )
		return generator.cell_sets[ CELLSET_FLOORS ][cell] or generator.cell_sets[ CELLSET_DOORS ][cell]
	end

	local width = core.resolve_range( rwidth )
	local floor = generator.styles[ level.style ].floor
	local y     = 10 + math.random(2*width) - width
	local fill  = cell
	for x = 1,MAXX do
		for w = 1,width do
			level:set_cell( x, w + y, fill )
		end
		if bridge and bridge_ok( x, y ) and bridge_ok( x, y + width + 1 ) then
			table.insert( bridges, coord( x, y ) )
		end
		if math.random(6) == 1 then 
			y = math.clamp( y + math.random(3) - 2, 3, MAXY - width - 2 )
		end
	end

	if bridge and #bridges > 0 then
		local dbridges = {}
		for i,c in ipairs( bridges ) do
			if bridges[i+1] and c.x == bridges[i+1].x-1 then
				table.insert( dbridges, { c, bridges[i+1] } )
			end
		end

		local count  = 0
		local dcount = 0
		if #dbridges == 0 or math.random(3) == 1 then
			count = math.min( #bridges, 3+math.random(3) )
		else
			dcount = 1 + math.random(2)
		end

		while count > 0 and #bridges > 0 do
			count = count - 1
			local c = table.random_remove( bridges )
			for w = 1,width do
				level:set_cell( coord( c.x, c.y + w ), bridge )
			end
		end

		while dcount > 0 and #dbridges > 0 do
			dcount = dcount - 1
			local cc = table.random_remove( dbridges )
			for w = 1,width do
				level:set_cell( coord( cc[1].x, cc[1].y + w ), bridge )
				level:set_cell( coord( cc[2].x, cc[2].y + w ), bridge )
			end
			if cc[1].x < 4 or cc[2].x > MAXX - 4 then
				dcount = dcount + 1
			end
		end
	end

end

function generator.vert_river( settings )
	assert( settings )
	assert( settings.cell )
	local cell     = settings.cell 
	local rwidth   = settings.width or { 2, 4 }
	local position = settings.position
	local bridge   = settings.bridge
	local brange   = settings.bridge_range
	local extra    = settings.bridge_extra or 0
	local floor = generator.styles[ level.style ].floor

	local function bridge_ok( x, y )
		if not bridge then return false end
		if brange and type(brange) == "table" then
			if not (y >= brange[1] and y <= brange[2]) then return false end
		end
		local cell = level:get_cell( x, y )
		return generator.cell_sets[ CELLSET_FLOORS ][cell] or generator.cell_sets[ CELLSET_DOORS ][cell]
	end

	local function execute( pos )
		local bridges = {}

		local pos   = pos or ( 18 + math.random(40) )
		local width = core.resolve_range( rwidth )
		local by    = 100
		local fill = cell
		local x    = math.clamp( pos, 3, MAXX - width - 3 )
		local function iteration(y)
			for w = 1,width do
				level:set_cell( coord( w + x, y ), fill )
			end
			if bridge and bridge_ok( x, y ) and bridge_ok( width+x+1, y ) then
				table.insert( bridges, coord( x, y ) )
			end
			if math.random(3) == 1 then 
				x = math.clamp( x + math.random(3) - 2, 3, MAXX - width - 3 )
			end
		end
		for y = 1, MAXY do
			iteration(y)
		end

		if bridge and #bridges > 0 then
			local dbridges = {}
			for i,c in ipairs( bridges ) do
				if bridges[i+1] and c.y == bridges[i+1].y-1 then
					table.insert( dbridges, { c, bridges[i+1] } )
				end
			end

			local count  = 0
			local dcount = 0
			if #dbridges == 0 or math.random(3) == 1 then
				count = math.min( #bridges, ( 1 + extra ) * 2 )
			else
				dcount = math.min( #dbridges, ( 1 + extra ) )
			end

			while count > 0 and #bridges > 0 do
				count = count - 1
				local c = table.random_remove( bridges )
				for w = 1,width do
					level:set_cell( coord( c.x + w, c.y ), bridge )
				end
			end

			while dcount > 0 and #dbridges > 0 do
				dcount = dcount - 1
				local cc = table.random_remove( dbridges )
				for w = 1,width do
					level:set_cell( coord( cc[1].x + w, cc[1].y ), bridge )
					level:set_cell( coord( cc[2].x + w, cc[2].y ), bridge )
				end
				if cc[1].y < 4 or cc[2].y > MAXY - 4 then
					dcount = dcount + 1
				end
			end
		end
	end

	if type(position) == "table" then
		for _,p in ipairs(position) do
			execute(p)
		end
	else
		execute(position)
	end
end

function generator.generate_rivers( settings )
	assert( settings )
	assert( settings.cell )
	local cell          = settings.cell 
	local bridge        = settings.bridge
	local allow_horiz   = not ( settings.vertical_only or false )
	local allow_more    = not ( settings.no_extra      or false )
	local destroy_items = not ( settings.no_destroy_items or false )

	if allow_horiz and math.random(4) == 1 then
		generator.horiz_river{ cell = cell, bridge = bridge }
	else
		local rsettings = {
			cell         = cell,
			width        = settings.width or {3,5},
			bridge       = bridge,
			bridge_range = settings.vert_bridge,	
			bridge_extra = settings.bridge_extra or 0,	  
		}

		if allow_more and math.random(3) == 1 then
			if math.random(4) == 1 then
				rsettings.width = {2,4}
				rsettings.position = {
					8  + math.random(20), 
					32 + math.random(16),
					50 + math.random(20)
				}
			else
				rsettings.position = { 
					8  + math.random(22), 
					48 + math.random(22),
				}	
			end
		end
		generator.vert_river( rsettings )
	end

	if destroy_items then
		local floor = generator.styles[ level.style ].floor
		for c in level:coords( cell ) do
			local item = level:get_item(c)
			if item then
				if not item.flags[ IF_NODESTROY] then
					item:destroy()
				else
					level:set_cell( c, floor )
				end
			end
		end
		if bridge then
			for c in level:coords( bridge ) do
				local item = level:get_item(c)
				if item and ( not item.flags[ IF_NODESTROY] ) then item:destroy() end
			end
		end
	end
end

local EVENT_FLOOD_BACK_LAG = 3

-- Starts an event flood of cell sweeping the level from its left side
-- ( direction 1 ) or right side ( direction -1 ). Two waves advance on their
-- own timers, the back half a step out of phase with the front:
-- - the front is a dominant flood ( see level:flood_front_step ); its first
--   step floods the whole edge column and marks it as front. It steps 25%
--   faster than the back, spreads around walls and overpowers every other
--   flood;
-- - the back starts EVENT_FLOOD_BACK_LAG steps behind and moves one column
--   every step ticks, overwriting whole columns including walls and part of
--   the next column. Its ragged edge becomes front, so the front also spreads
--   through the walls it breaks, starting on the front's next step.
-- Floods started with level:start_flood never enter cell.
function generator.event_flood_start( cell, direction, step )
	local edge = MAXX
	if direction == 1 then edge = 1 end
	level.data.event = {
		cell       = cell,
		direction  = direction,
		edge       = edge,
		step       = step,
		front_step = math.max( math.floor( step * 0.8 ), 1 ),
		front_time = 0,
		back_time  = math.floor( step / 2 ),
		seeded     = false,
		back       = edge - ( EVENT_FLOOD_BACK_LAG + 1 ) * direction,
	}
	level:yield_floods_to( cell )
end

-- Marks c as front for level:flood_front_step if it holds cell, so the front
-- spreads from it on its next step.
local function event_flood_mark( c, nid )
	if level:get_cell( c ) == nid then
		level:set_light_flag( c, LFFLOOD, true )
	end
end

-- Advances the back by one column and marks its ragged edge as front.
local function event_flood_back_step( data, destroy )
	local dir   = data.direction
	data.back   = data.back + dir
	local back  = data.back
	local ahead = back + dir
	if back < 1 or back > MAXX then return end
	local nid = cells[ data.cell ].nid
	for y = 1,MAXY do
		level:flood_tile( coord( back, y ), data.cell, destroy )
	end
	local partial = ahead >= 1 and ahead <= MAXX
	local switch  = false
	for y = 1,MAXY do
		local edge = back
		if partial then
			if switch then
				level:flood_tile( coord( ahead, y ), data.cell, destroy )
				edge = ahead
			end
			if math.random(4) == 1 then switch = not switch end
		end
		event_flood_mark( coord( edge, y ), nid )
	end
	level:recalc_fluids()
end

-- Spreads the front one step, only from the back's column onwards where it
-- still matters; its first step floods the edge column and marks it as front.
local function event_flood_front_step( data, destroy )
	local dir = data.direction
	if not data.seeded then
		data.seeded = true
		local nid = cells[ data.cell ].nid
		for y = 1,MAXY do
			local c = coord( data.edge, y )
			level:flood_tile( c, data.cell, destroy )
			event_flood_mark( c, nid )
		end
		level:recalc_fluids()
		return
	end
	local back = data.back
	if dir == 1 and back <= MAXX then
		level:flood_front_step( data.cell, generator.cell_lists[ CELLSET_WALLS ], area( math.max( back, 1 ), 1, MAXX, MAXY ), true )
	elseif dir == -1 and back >= 1 then
		level:flood_front_step( data.cell, generator.cell_lists[ CELLSET_WALLS ], area( 1, 1, math.min( back, MAXX ), MAXY ), true )
	end
end

function generator.event_flood_setup( params )
	assert( params.cell, "event_flood_setup: .cell required!" )
	assert( params.stairs, "event_flood_setup: .stairs required!" )
	local direction = (math.random(2)*2)-3
	local step      = math.max( 200 - level.danger_level - DIFFICULTY * 5, params.min_step or 40 )
	if params.rush_danger and level.danger_level > params.rush_danger and math.random(5) == 1 then
		step = 25
	end
	generator.event_flood_start( params.cell, direction, step )

	local left  = generator.safe_empty_coord( area(2,2,20,19) )
	local right = generator.safe_empty_coord( area(60,2,78,19) )

	for c in level:coords( params.stairs ) do
		level.map[ c ] = generator.styles[ level.style ].floor
	end

	if direction == 1 then left, right = right, left end
	player:displace( right )
	level.map[ left ] = params.stairs
end

function generator.events_flood_tick()
	local data    = level.data.event
	local destroy = cells[ data.cell ].flags[ CF_HAZARD ]
	-- The front goes first, so seeds the back places spread only on a later step.
	data.front_time = data.front_time + 1
	if data.front_time >= data.front_step then
		data.front_time = 0
		event_flood_front_step( data, destroy )
	end
	data.back_time = data.back_time + 1
	if data.back_time >= data.step then
		data.back_time = 0
		event_flood_back_step( data, destroy )
	end
end
