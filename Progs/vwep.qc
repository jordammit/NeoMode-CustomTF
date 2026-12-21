/*
=======================================================================

	VISIBLE WEAPONS (ZQ_VWEP)                               -]STALLION[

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
float vwep_plain; // STAL: the vwep models are precached as plain models too
float vwep_neo; // STAL: vwneo.mdl, vwplayer.mdl with the Neo Mode skins baked in
// Read by the engine by name - don't rename.
.float() customizeentityforclient;
.float vw_plainmodel;  // read by the engine by name - don't rename
.float vw_plainskin;   // read by the engine by name - don't rename
.float vw_plainview;   // set by the engine: this viewer's client can't draw vweps
.entity vw_plainwep;   // STAL: the gun those viewers see on this player
.float vw_plainslot;   // its vwep slot
float vwep_neomi;      // vwneo.mdl's model index
float vwep_playermi;   // player.mdl's
float vwep_oldon;      // localinfo vwep_oldclients, read every second
float vwep_oldnext;
float(entity p, entity viewer) Indicator_Lead;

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

// STAL: a slot's model, in the order VWEP_Precache registers them
string(float vw) VWEP_ModelName =
{
	if (vw == #VW_AXE)		return "progs/w_axe.mdl";
	if (vw == #VW_KNIFE)	return "progs/w_knife.mdl";
	if (vw == #VW_KNIFE2)	return "progs/w_knife2.mdl";
	if (vw == #VW_GRAP)		return "progs/w_grap.mdl";
	if (vw == #VW_SPANNER)	return "progs/w_span.mdl";
	if (vw == #VW_MEDIKIT)	return "progs/w_bio.mdl";
	if (vw == #VW_SHOT)		return "progs/w_shot.mdl";
	if (vw == #VW_SHOT2)	return "progs/w_shot2.mdl";
	if (vw == #VW_NAIL)		return "progs/w_nail.mdl";
	if (vw == #VW_NAIL2)	return "progs/w_nail2.mdl";
	if (vw == #VW_ROCK)		return "progs/w_rock.mdl";
	if (vw == #VW_ROCK2)	return "progs/w_rock2.mdl";
	if (vw == #VW_ROCKFL)	return "progs/w_rockfl.mdl";
	if (vw == #VW_LIGHT)	return "progs/w_light.mdl";
	if (vw == #VW_SRIFLE)	return "progs/w_srifle.mdl";
	if (vw == #VW_ASSCAN)	return "progs/w_asscan2.mdl";
	if (vw == #VW_RAIL)		return "progs/w_rail.mdl";
	if (vw == #VW_AIRGUN)	return "progs/w_airgun.mdl";
	if (vw == #VW_LASERG)	return "progs/w_laserg2.mdl";
	return "progs/vwplayer.mdl";
};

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

	// STAL: as plain models too, for the Jump Kit's leaning stand-in
	local float i;
	local string mname;

	vwep_plain = #FALSE;
	if (infokey(world, "jumpkit_vwep") == "off")
		return; // 20 more models: off for maps near the 256 old clients take
	i = 0;
	while (i <= #VW_LASERG)
	{
		mname = VWEP_ModelName(i);
		precache_model(mname);
		i = i + 1;
	}
	vwep_plain = #TRUE;
	vwep_neo = #FALSE;
	if (!neo)
		return;
	precache_model("progs/vwneo.mdl"); // for z>fuh>ezQuake viewers of a Jump Kit run
	vwep_neo = #TRUE;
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

// STAL: the slot for what self is holding
float() VWEP_Pick =
{
	local float cw, vw, dw;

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
	else if (cw == #WEAP_PLASMAGUN)			vw = #VW_LASERG; // STAL: no plasma gun vwep model
	else if (self.is_building)				vw = #VW_SPANNER;	// current_weapon is 0 while building
	else
		vw = #VW_NONE;

	// A disguised spy holding a gun shows the gun their disguise class
	// would carry. Anything above WEAP_AXE is a gun; melee stays honest.
	if (self.is_undercover == 1 && self.undercover_skin != 0 && (cw > #WEAP_AXE || cw == #WEAP_PLASMAGUN)) // STAL: the plasma gun bit is below the axe
	{
		dw = VWEP_DisguiseWeapon(self.undercover_skin);
		if (dw)
			vw = dw;
	}

	return vw;
};

// Sets self.vw_index from what self is holding. Cheap; called every frame.
void() VWEP_Update =
{
	local float vw;

	if (!vwep_enabled)
		return;

	// Only dress the real player model. Eyes (invisible), the null model,
	// gibbed heads and observers all draw as-is.
	if (self.modelindex != modelindex_player)
	{
		self.vw_index = #VW_NONE;
		return;
	}

	vw = VWEP_Pick();
	self.vw_index = vw;
};

// STAL: vwneo.mdl skin: 1 Neo, 2 Agent Smith, 0 none
float(entity p) VWEP_NeoSkin =
{
	local string st;
	local float tskin, topc, botc;

	if (!vwep_neo)
		return 0;
	st = infokey(p, "skin");
	if (st == "neo")
		tskin = 1;
	else if (st == "asmith")
		tskin = 2;
	else
		return 0;
	st = infokey(p, "topcolor");
	topc = stof(st);
	st = infokey(p, "bottomcolor");
	botc = stof(st);
	// vwneo.mdl has Neo Mode's team colours baked in
	if (tskin == 1)
	if (topc != #DARKGREEN - 1 || botc != #DARKGREEN - 1)
		return 0;
	if (tskin == 2)
	if (topc != #WHITE - 1 || botc != #WHITE - 1)
		return 0;
	return tskin;
};

// STAL: shown only to clients without vwep support, where the player is
float() VWEP_PlainCustomize =
{
	local entity p;
	local float lead;

	p = self.owner;
	if (p.vw_plainwep != self || !p.is_connected)
		return #FALSE;
	if (!p.vw_plainmodel || p.modelindex != vwep_playermi)
		return #FALSE; // invisible, gibbed or on a Jump Kit stand-in
	if (!other.vw_plainview || other == p)
		return #FALSE;
	// the client draws the player ahead of the last packet
	self.origin = self.oldorigin;
	lead = Indicator_Lead(p, other);
	if (lead)
		self.origin = self.oldorigin + p.velocity * lead;
	return #TRUE;
};

void() VWEP_PlainThink =
{
	if (self.owner.vw_plainwep != self)
	{
		dremove(self);
		return;
	}
	self.nextthink = time + 1;
};

// STAL: from PlayerPostThink. Clients without vwep support get the player
// as vwneo.mdl from the engine, plus this gun; Neo Mode skins only.
void() VWEP_PlainUpdate =
{
	local entity wep;
	local float tskin, slot, side;
	local string st;

	if (!vwep_neo)
		return;
	if (time >= vwep_oldnext)
	{
		vwep_oldnext = time + 1;
		st = infokey(world, "vwep_oldclients");
		vwep_oldon = #TRUE;
		if (st == "off")
			vwep_oldon = #FALSE;
	}
	if (!vwep_neomi)
	{
		wep = spawn();
		setmodel(wep, "progs/vwneo.mdl");
		vwep_neomi = wep.modelindex;
		setmodel(wep, "progs/player.mdl");
		vwep_playermi = wep.modelindex;
		dremove(wep);
	}

	slot = 0;
	tskin = 0;
	if (vwep_oldon)
	{
		tskin = VWEP_NeoSkin(self);
		if (tskin)
			slot = self.vw_index;
	}
	wep = self.vw_plainwep;
	if (!slot)
	{
		self.vw_plainmodel = 0;
		self.vw_plainskin = 0;
		if (wep)
		{
			wep.modelindex = 0;
			wep.vw_plainslot = 0;
		}
		return;
	}
	self.vw_plainmodel = vwep_neomi;
	self.vw_plainskin = tskin;

	if (!wep)
	{
		wep = spawn();
		wep.classname = "vwep_plain";
		wep.owner = self;
		wep.movetype = #MOVETYPE_NONE;
		wep.solid = #SOLID_NOT;
		wep.customizeentityforclient = VWEP_PlainCustomize;
		wep.think = VWEP_PlainThink;
		wep.nextthink = time + 1;
		self.vw_plainwep = wep;
	}
	if (wep.vw_plainslot != slot)
	{
		st = VWEP_ModelName(slot);
		setmodel(wep, st);
		setsize(wep, '0 0 0', '0 0 0');
		wep.vw_plainslot = slot;
	}
	setorigin(wep, self.origin);
	wep.oldorigin = self.origin;
	wep.frame = self.frame;

	// the angles QW clients give a player: a third of the pitch, and
	// V_CalcRoll * 4 at the default cl_rollangle 2, cl_rollspeed 200
	wep.angles_x = self.v_angle_x / -3;
	wep.angles_y = self.v_angle_y;
	makevectors('0 1 0' * self.v_angle_y);
	side = self.velocity * v_right;
	if (side < 0)
	{
		if (side > -200)
			wep.angles_z = side * 2 / 200 * 4;
		else
			wep.angles_z = -8;
	}
	else
	{
		if (side < 200)
			wep.angles_z = side * 2 / 200 * 4;
		else
			wep.angles_z = 8;
	}
};
