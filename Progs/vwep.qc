/*
=======================================================================

	VISIBLE WEAPONS (ZQ_VWEP)

	Ported from MegaTF's VWEPS_SetModel. Lets other players see the
	weapon someone is actually holding, instead of the gun baked into
	player.mdl.

	How it works: in worldspawn we hand the server an ordered list of
	models. Slot 0 is vwplayer.mdl (a player.mdl with no gun); slots
	1..31 are w_*.mdl weapon models. The server stuffs that list to
	vwep-aware clients, then sends each player's .vw_index every frame.
	The client draws vwplayer.mdl plus the w_*.mdl in that slot.
	.vw_index 0 means "draw the plain player.mdl" as usual.

	Needs a ZQ_VWEP server (PQWSV, MVDSV, FTE) and a vwep-aware client
	(ezQuake, FTE, ZQuake) with the models in fortress/progs/. Anyone
	else just sees the normal player.mdl.

	Every model registered here MUST have the same 143 frames as
	player.mdl, or the weapon will float/snap during animations.
	Extra frames after 142 are fine (players never use them), e.g.
	w_laserg2.mdl has 151. (w_mac10, w_laserg and w_proxgren have too
	few, so they're not used.)

	Set localinfo "vweps" "off" to disable.

=======================================================================
*/

float(string extname) checkextension = #99;
// PQWSV returns the slot number as an int, not a float, so the return
// value is useless. Slots are fixed by registration order instead.
float(string s) precache_vwep_model = #532;

.float vw_index;	// read by the engine by name - don't rename

float vwep_enabled;

// Slot numbers - MUST match the order of precache_vwep_model() calls below
#define VW_NONE 	0	// slot 0 is vwplayer.mdl; as an index it means "no vwep"
#define VW_AXE		1
#define VW_KNIFE	2
#define VW_KNIFE2	3
#define VW_GRAP 	4
#define VW_SPANNER	5
#define VW_MEDIKIT	6
#define VW_SHOT 	7
#define VW_SHOT2	8
#define VW_NAIL 	9
#define VW_NAIL2	10
#define VW_ROCK 	11
#define VW_ROCK2	12
#define VW_ROCKFL	13
#define VW_LIGHT	14
#define VW_SRIFLE	15
#define VW_ASSCAN	16
#define VW_RAIL 	17
#define VW_AIRGUN	18
#define VW_LASERG	19

void() VWEP_Precache =
{
	vwep_enabled = #FALSE;

	if (infokey(world, "vweps") == "off")
		return;

	// Only call checkextension if the engine says it has it. On old
	// cpqwsv builds (OLD_BUILTINS), #99 is setinfo instead.
	if (!cvar("pr_checkextension"))
		return;
	if (!checkextension("ZQ_VWEP"))
		return;

	precache_vwep_model("progs/vwplayer.mdl");	// 0 - must be first
	precache_vwep_model("progs/w_axe.mdl"); 	// 1
	precache_vwep_model("progs/w_knife.mdl");	// 2
	precache_vwep_model("progs/w_knife2.mdl");	// 3
	precache_vwep_model("progs/w_grap.mdl");	// 4
	precache_vwep_model("progs/w_span.mdl");	// 5
	precache_vwep_model("progs/w_bio.mdl"); 	// 6
	precache_vwep_model("progs/w_shot.mdl");	// 7
	precache_vwep_model("progs/w_shot2.mdl");	// 8
	precache_vwep_model("progs/w_nail.mdl");	// 9
	precache_vwep_model("progs/w_nail2.mdl");	// 10
	precache_vwep_model("progs/w_rock.mdl");	// 11
	precache_vwep_model("progs/w_rock2.mdl");	// 12
	precache_vwep_model("progs/w_rockfl.mdl");	// 13
	precache_vwep_model("progs/w_light.mdl");	// 14
	precache_vwep_model("progs/w_srifle.mdl");	// 15
	precache_vwep_model("progs/w_asscan2.mdl"); // 16
	precache_vwep_model("progs/w_rail.mdl");	// 17
	precache_vwep_model("progs/w_airgun.mdl");	// 18
	precache_vwep_model("progs/w_laserg2.mdl"); // 19

	vwep_enabled = #TRUE;
};

// What a disguised spy appears to carry. 0 = show their real weapon.
float(float pc) VWEP_DisguiseWeapon =
{
	if (pc == #PC_SCOUT)	return #VW_NAIL;
	if (pc == #PC_SNIPER)	return #VW_SRIFLE;
	if (pc == #PC_SOLDIER)	return #VW_ROCK2;
	if (pc == #PC_DEMOMAN)	return #VW_ROCK;
	if (pc == #PC_MEDIC)	return #VW_NAIL2;
	if (pc == #PC_HVYWEAP)	return #VW_ASSCAN;
	if (pc == #PC_PYRO) 	return #VW_ROCKFL;
	if (pc == #PC_SPY)		return #VW_SHOT2;
	if (pc == #PC_ENGINEER) return #VW_RAIL;
	return 0;
};

// Sets self.vw_index from what self is holding. Cheap; called every frame.
void() VWEP_Update =
{
	local float cw, vw, dw;

	if (!vwep_enabled)
		return;

	// Only dress the real player model. Eyes (invisible), the null model,
	// gibbed heads and observers all draw as-is.
	if (self.modelindex != modelindex_player)
	{
		self.vw_index = #VW_NONE;
		return;
	}

	cw = self.current_weapon;

	if (self.playerclass == #PC_CUSTOM && (self.done_custom & #CUSTOM_BUILDING))
		vw = #VW_NONE;
	else if (cw == #WEAP_AXE)
	{
		if (self.cutf_items & #CUTF_KNIFE)
		{
			if (BitPresentOnJobs(self, #JOB_BLOODY_KNIFE))
				vw = #VW_KNIFE2;
			else
				vw = #VW_KNIFE;
		}
		else
			vw = #VW_AXE;
	}
	else if (cw == #WEAP_HOOK)				vw = #VW_GRAP;
	else if (cw == #WEAP_SPANNER)			vw = #VW_SPANNER;
	else if (cw == #WEAP_MEDIKIT)			vw = #VW_MEDIKIT;
	else if (cw == #WEAP_SHOTGUN)			vw = #VW_SHOT;
	else if (cw == #WEAP_TRANQ) 			vw = #VW_SHOT;
	else if (cw == #WEAP_SUPER_SHOTGUN) 	vw = #VW_SHOT2;
	else if (cw == #WEAP_NAILGUN)			vw = #VW_NAIL;
	else if (cw == #WEAP_SNG)				vw = #VW_NAIL2;
	else if (cw == #WEAP_LIGHT_ASSAULT) 	vw = #VW_NAIL2;	// uses v_nail2 too
	else if (cw == #WEAP_GRENADE_LAUNCHER)	vw = #VW_ROCK;
	else if (cw == #WEAP_DAEDALUS)			vw = #VW_ROCK;
	else if (cw == #WEAP_ROCKET_LAUNCHER)	vw = #VW_ROCK2;
	else if (cw == #WEAP_INCENDIARY)		vw = #VW_ROCK2;
	else if (cw == #WEAP_FLAMETHROWER)		vw = #VW_ROCKFL;
	else if (cw == #WEAP_LIGHTNING) 		vw = #VW_LIGHT;
	else if (cw == #WEAP_LASERCANNON)		vw = #VW_LASERG;
	else if (cw == #WEAP_SNIPER_RIFLE)		vw = #VW_SRIFLE;
	else if (cw == #WEAP_AUTO_RIFLE)		vw = #VW_SRIFLE;
	else if (cw == #WEAP_ASSAULT_CANNON)	vw = #VW_ASSCAN;
	else if (cw == #WEAP_RAILGUN)			vw = #VW_RAIL;
	else if (cw == #WEAP_MAUSER)			vw = #VW_RAIL;
	else if (cw == #WEAP_AIRF)				vw = #VW_AIRGUN;
	else if (self.is_building)				vw = #VW_SPANNER;	// current_weapon is 0 while building
	else
		vw = #VW_NONE;

	// A disguised spy holding a gun shows the gun their disguise class
	// would carry. Anything above WEAP_AXE is a gun; melee stays honest.
	if (self.is_undercover == 1 && self.undercover_skin != 0 && cw > #WEAP_AXE)
	{
		dw = VWEP_DisguiseWeapon(self.undercover_skin);
		if (dw)
			vw = dw;
	}

	self.vw_index = vw;
};
