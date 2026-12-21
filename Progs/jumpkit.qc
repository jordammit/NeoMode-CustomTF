// STAL: Jump Kit: wall running and double jump, rules from Daniel Alden's Titanfall 2 write-up
// Clients predict normal gravity, so velocity is set each frame, like Hover Boots

#define JK_WALL_DIST     28    // wall within this to start a run
#define JK_WALL_KEEP     36    // wall within this to keep running
#define JK_MAX_NORMZ     0.05  // walls must be this close to vertical
#define JK_FACE_DOT      0.866 // facing within 30 degrees of the wall: no run
#define JK_SAME_DOT      0.866 // normals this close count as the same wall
#define JK_KICK          90    // upward speed on starting a run
#define JK_PULL          20    // pull into the wall
#define JK_TIME          1.6   // longest run
#define JK_AWAY_TIME     0.2   // time off the wall before the run ends
#define JK_EXIT_PUSH     300   // push off the wall on releasing jump
#define JK_COOLDOWN      0.5   // no new run this soon after one
#define JK_MIN_FWD       100   // forward speed needed to start a run
#define JK_JUMP          270   // wall jump and double jump up speed
#define JK_VIEW_ROLL     0     // view tilt while running, 0 = off: FTE levels it, ezQuake ignores it
#define JK_BODY_ROLL     20    // model tilt others see, 0 = off
#define JK_ROLL_RESEND   0.3   // resend a lost view tilt this often

.vector movement;      // read by the engine by name - don't rename
.float jk_running;     // TRUE while on a wall
.float jk_end;         // run times out
.float jk_away;        // time the wall was lost, 0 = on it
.float jk_cool;        // no new run before this
.float jk_dbl;         // double jump left
.float jk_ground;      // touched the ground since the last run
.vector jk_normal;     // the wall's normal
.vector jk_lastnorm;   // last run's wall, for the same-wall rule
.entity jk_body;       // the tilted stand-in others see
.float jk_bodyidx;     // the model it stands in for
.float jk_roll;        // view tilt we want
.float jk_side;        // wall side: 1 right, -1 left
.float jk_rollhold;    // our setangle isn't sent yet
.float jk_rollnext;    // next resend allowed
.float jk_rolluse;     // we have tilted this view
.float jk_rolltries;   // sends since the tilt changed
#define JK_TILT          5     // ezQuake view tilt, degrees; localinfo jumpkit_tilt (negative flips it)
.float jk_tilt;        // view tilt: 0 off, 1 on, 2 easing off
.float jk_tiltnext;    // next tilt step
.float jk_lean;        // model tilt this run; localinfo jumpkit_lean
.entity jk_wep;        // STAL: the stand-in's vwep
.float jk_vw;          // its vwep slot, 0 none
.float jk_fresh;       // STAL: ground jump: 1 just jumped, 2 in the air
.float jk_jumptime;    // when it jumped
.float jk_jumpz;       // height it jumped from
.float jk_minz;        // a run starts above this, or below jk_jumpz
.float jk_runspd;      // run speed, the speed it had before the run
float jk_vwmodel;      // STAL: vwplayer.mdl's model index
float jk_vwneomodel;   // vwneo.mdl's
.float jk_tskin;       // the stand-in's vwneo.mdl skin, 0 none
float(entity who) JK_TiltClient;

// Looks for a runnable wall along dir; sets trace_plane_normal
float(vector dir, float dist) JK_FindWall =
{
	traceline(self.origin, self.origin + dir * dist, #TRUE, self);
	if (trace_fraction == 1)
		return #FALSE;
	if (trace_ent.solid != #SOLID_BSP)
		return #FALSE;
	if (fabs(trace_plane_normal_z) > #JK_MAX_NORMZ)
		return #FALSE;
	return #TRUE;
};

float() JK_BodyCustomize =
{
	local float kind;

	if (self.owner.jk_body != self)
		return #FALSE;
	if (other == self.owner)
		return #FALSE; // the runner has the tilted view instead
	if (self.jk_vw > 0)
	{
		// STAL: ezQuake skins and colours player.mdl only, FTE any model
		kind = JK_TiltClient(other);
		self.skin = self.owner.skin;
		if (kind == 2)
			self.modelindex = jk_vwmodel;
		else if (self.jk_tskin)
		{
			self.modelindex = jk_vwneomodel; // the team's skin baked in
			self.skin = self.jk_tskin;
		}
		else
			self.modelindex = self.owner.jk_bodyidx;
	}
	return #TRUE;
};

// STAL: the stand-in's vwep, shown like the stand-in
float() JK_WepCustomize =
{
	local entity body;
	local float kind;

	body = self.owner.jk_body;
	if (body.jk_wep != self)
		return #FALSE;
	if (other == self.owner)
		return #FALSE;
	kind = JK_TiltClient(other);
	if (kind != 2)
	if (!body.jk_tskin)
		return #FALSE; // STAL: they see player.mdl's own gun
	return #TRUE;
};

void() JK_BodyThink =
{
	if (self.owner.jk_body != self)
	{
		if (self.jk_wep)
			dremove(self.jk_wep);
		dremove(self);
		return;
	}
	self.nextthink = time + 0.5;
};

// STAL: dresses the stand-in as vweps do: vwplayer.mdl and the weapon's model
void(entity body) JK_BodyWeapon =
{
	local float vw;
	local entity wep;
	local string mname;

	vw = 0;
	if (vwep_plain)
	if (self.jk_bodyidx == modelindex_player)
		vw = VWEP_Pick();
	if (vw == body.jk_vw)
		return;
	body.jk_vw = vw;
	wep = body.jk_wep;
	if (!vw)
	{
		body.modelindex = self.jk_bodyidx;
		if (wep)
			wep.modelindex = 0;
		return;
	}
	setmodel(body, "progs/vwplayer.mdl");
	jk_vwmodel = body.modelindex;
	if (vwep_neo)
	{
		setmodel(body, "progs/vwneo.mdl");
		jk_vwneomodel = body.modelindex;
		body.modelindex = jk_vwmodel;
	}
	setsize(body, '0 0 0', '0 0 0');
	if (!wep)
	{
		wep = spawn();
		wep.classname = "jk_bodywep";
		wep.owner = self;
		wep.movetype = #MOVETYPE_NONE;
		wep.solid = #SOLID_NOT;
		wep.customizeentityforclient = JK_WepCustomize;
		body.jk_wep = wep;
	}
	mname = VWEP_ModelName(vw);
	setmodel(wep, mname);
	setsize(wep, '0 0 0', '0 0 0');
};

// STAL: the friend/foe triangle shows over the stand-in
float(entity p) JK_HasBody =
{
	if (p.jk_body)
		return #TRUE;
	return #FALSE;
};

void() JK_BodyRemove =
{
	if (!self.jk_body)
		return;
	if (self.jk_body.jk_wep)
		dremove(self.jk_body.jk_wep); // STAL
	dremove(self.jk_body);
	self.jk_body = world;
	if (self.modelindex == 0)
		self.modelindex = self.jk_bodyidx;
};

// Swaps the player model for a stand-in that can roll
void() JK_BodyStart =
{
	local entity body;

	if (!self.jk_lean) // STAL: was JK_BODY_ROLL, now localinfo too
		return;
	// not modelindex_player: tfort.qc zeroes it while anyone has no class
	if (!self.modelindex || self.modelindex == modelindex_eyes || self.modelindex == modelindex_null)
		return; // invisible
	if (self.jk_body)
		return;

	body = spawn();
	body.classname = "jk_body";
	body.owner = self;
	body.movetype = #MOVETYPE_NONE;
	body.solid = #SOLID_NOT;
	setmodel(body, "progs/player.mdl");
	body.modelindex = self.modelindex;
	setsize(body, '0 0 0', '0 0 0');
	body.customizeentityforclient = JK_BodyCustomize;
	body.think = JK_BodyThink;
	body.nextthink = time + 0.5;

	self.jk_body = body;
	self.jk_bodyidx = self.modelindex;
	self.modelindex = 0; // clients skip a player with no model
	body.jk_vw = -1; // STAL
	body.jk_tskin = VWEP_NeoSkin(self);
	JK_BodyWeapon(body);
};

// STAL: from PlayerPostThink, after CheckPowerups puts the model back
void() JK_BodyKeep =
{
	if (!self.jk_body)
		return;
	if (self.modelindex == self.jk_bodyidx)
		self.modelindex = 0;
	else if (self.modelindex != 0)
		JK_BodyRemove(); // invisible now, or a new model
};

// STAL: a localinfo number, or the default
float(string key, float def, float lo, float hi) JK_Setting =
{
	local string st;
	local float f;

	st = infokey(world, key);
	if (st == "")
		return def;
	f = stof(st);
	if (f < lo)
		f = lo;
	if (f > hi)
		f = hi;
	return f;
};

// STAL: 0 to 1 with 7 decimals, for stuffcmd (ftos gives only one)
string(float x) JK_Dec =
{
	local float num;
	local string st, pad;

	num = floor(x * 10000000 + 0.5);
	if (num <= 0)
		return "0";
	if (num >= 10000000)
		return "1";
	st = ftos(num);
	pad = "0.";
	if (num < 10) pad = "0.000000";
	else if (num < 100) pad = "0.00000";
	else if (num < 1000) pad = "0.0000";
	else if (num < 10000) pad = "0.000";
	else if (num < 100000) pad = "0.00";
	else if (num < 1000000) pad = "0.0";
	st = strcat(pad, st);
	return st;
};

float() JK_ViewShaken =
{
	if (self.tfstate & #TFSTATE_CONCUSSIONED)
		return #TRUE;
	if (HasJobAndActive(self, #JOB_BERSERKER))
		return #TRUE;
	return #FALSE;
};

// STAL: 1 ezQuake, 2 FTE, 0 a client without the idle sway tilt
float(entity who) JK_TiltClient =
{
	local string st;

	st = infokey(who, "*ver");
	st = substr(st, 0, 4);
	if (st == "FO v")
		return 2; // FortressOne 1.1 and later, built on FTE
	st = substr(st, 0, 3);
	if (st == "FTE" || st == "fte")
		return 2;
	st = infokey(who, "*client");
	st = substr(st, 0, 11);
	if (st == "FortressOne")
		return 1; // FortressOne 1.0, built on ezQuake
	st = substr(st, 0, 7);
	if (st == "ezQuake" || st == "EZQuake")
		return 1;
	if (who.cltype == #CLTYPE_PROZACQW || who.cltype == #CLTYPE_FUHQUAKE || who.cltype == #CLTYPE_ZQUAKE)
		return 1; // ezQuake's forebears: same clock
	return 0;
};

void(float full) JK_TiltRestore =
{
	if (full)
		stuffcmd(self, "v_idlescale 0;");
	stuffcmd(self, "v_iroll_level 0.1;v_iroll_cycle 0.5;v_ipitch_level 0.3;v_iyaw_level 0.3\n");
	self.jk_tilt = 0;
	self.jk_tiltnext = 0;
};

// STAL: view tilt by ezQuake's idle sway, its sine held at the peak (cl.time starts at map load)
// Idlescale 100 as concussion sends, so a conc can't make the tilt jump
void(float side) JK_TiltStart =
{
	local float amt, est, cyc, lvl, shaken, kind;
	local string st;

	if (self.jk_tilt == 1)
		return;
	amt = JK_Setting("jumpkit_tilt", #JK_TILT, -45, 45);
	if (!amt)
		return;
	kind = JK_TiltClient(self);
	if (!kind)
		return; // other clients keep their own time
	shaken = JK_ViewShaken();
	if (shaken)
		return;

	est = time - self.playertime + 0.3 + #JK_TIME / 2; // its cl.time mid-run, roughly
	if (kind == 2)
		est = time + #JK_TIME / 2; // FTE's cl.time is the server's clock
	if (est < 10)
		return; // too soon after joining to guess it
	cyc = 1.5707963 / est;

	st = JK_Dec(cyc);
	stuffcmd(self, "v_iyaw_level 0;v_ipitch_level 0;v_iroll_cycle ");
	stuffcmd(self, st);
	stuffcmd(self, ";v_iroll_level ");
	lvl = amt / 100 * (0 - side); // lean away from the wall
	if (lvl < 0)
	{
		stuffcmd(self, "-");
		lvl = 0 - lvl;
	}
	st = JK_Dec(lvl);
	stuffcmd(self, st);
	stuffcmd(self, ";v_idlescale 50\n"); // halfway, the rest next step
	self.jk_tilt = 1;
	self.jk_tiltnext = time + 0.05;
};

// STAL: from PlayerPostThink: eases the view tilt in and out
void() JK_TiltThink =
{
	local float shaken;

	if (!self.jk_tilt)
		return;
	shaken = JK_ViewShaken();
	if (shaken)
	{
		JK_TiltRestore(#FALSE); // leave its idlescale alone
		return;
	}
	if (!self.jk_tiltnext || time < self.jk_tiltnext)
		return;
	if (self.jk_tilt == 1)
	{
		stuffcmd(self, "v_idlescale 100\n");
		self.jk_tiltnext = 0;
		return;
	}
	JK_TiltRestore(#TRUE);
};

void() JK_TiltStop =
{
	local float shaken;

	if (self.jk_tilt != 1)
		return;
	shaken = JK_ViewShaken();
	if (shaken)
	{
		JK_TiltRestore(#FALSE);
		return;
	}
	stuffcmd(self, "v_idlescale 50\n");
	self.jk_tilt = 2;
	self.jk_tiltnext = time + 0.05;
};

// STAL: on joining, in case a map change cut a tilt short
void() JK_TiltClear =
{
	local float kind;

	kind = JK_TiltClient(self);
	if (kind)
		JK_TiltRestore(#FALSE);
};

void() JK_StopRun =
{
	if (self.jk_running)
	{
		self.jk_running = #FALSE;
		self.jk_cool = time + #JK_COOLDOWN;
		self.jk_lastnorm = self.jk_normal;
		self.jk_ground = #FALSE;
		self.jk_dbl = #TRUE;
	}
	if (self.jk_roll)
		self.jk_rolltries = 0;
	self.jk_roll = 0;
	JK_BodyRemove();
	JK_TiltStop(); // STAL
};

void() JK_Reset =
{
	JK_StopRun();
	self.jk_cool = 0;
	self.jk_dbl = #TRUE;
	self.jk_ground = #TRUE;
	self.jk_lastnorm = '0 0 0';
	self.jk_fresh = 0; // STAL
};

// STAL: from PlayerJump, on a jump off the ground
void() JK_GroundJump =
{
	self.jk_fresh = 1;
	self.jk_jumptime = time;
	self.jk_jumpz = self.origin_z;
};

float() JK_CanRun =
{
	if (!(self.cutf3_items & #CUTF3_JUMP_KIT))
		return #FALSE;
	if (self.health <= 0 || self.deadflag || self.is_feigning)
		return #FALSE;
	if (self.playerclass == #PC_UNDEFINED || (self.done_custom & #CUSTOM_BUILDING))
		return #FALSE;
	if (self.flags & #FL_FINALIZED)
		return #FALSE;
	if (self.tfstate & #TFSTATE_PSIONIZED)
		return #FALSE;
	if (self.waterlevel >= 2 || self.hook_out)
		return #FALSE;
	return #TRUE;
};

void(vector norm, float side) JK_StartRun =
{
	self.jk_running = #TRUE;
	self.jk_normal = norm;
	self.jk_end = time + #JK_TIME;
	self.jk_away = 0;
	self.jk_dbl = #TRUE;
	self.jk_fresh = 0; // STAL
	self.jk_runspd = vlen(self.velocity - '0 0 1' * self.velocity_z); // STAL: no speed gain
	if (self.velocity_z < #JK_KICK)
		self.velocity_z = #JK_KICK;
	self.jk_side = side;
	self.jk_roll = #JK_VIEW_ROLL * (0 - side); // lean away from the wall
	self.jk_rolltries = 0;
	self.jk_lean = JK_Setting("jumpkit_lean", #JK_BODY_ROLL, -90, 90); // STAL
	JK_BodyStart();
	JK_TiltStart(side); // STAL
	if (!(self.cutf_items & #CUTF_STEALTH))
		sound(self, #CHAN_BODY, "player/land.wav", 0.5, #ATTN_NORM);
};

void() JK_JumpSound =
{
	if (!(self.cutf_items & #CUTF_STEALTH))
		sound(self, #CHAN_BODY, "player/plyrjmp8.wav", 1, #ATTN_NORM);
};

// Jumps off the wall and ends the run
void() JK_LeaveWall =
{
	local vector vel;

	vel = self.velocity;
	vel = vel - self.jk_normal * (vel * self.jk_normal);
	vel = vel + self.jk_normal * #JK_EXIT_PUSH;
	vel_z = #JK_JUMP;
	self.velocity = vel;
	JK_StopRun();
	JK_JumpSound();
};

// Called from PlayerPreThink, before the move
void() JK_PreThink =
{
	local vector fwd, rgt, along, vel;
	local float side, dot, runspd, grav;

	if (!JK_CanRun())
	{
		if (self.jk_running)
			JK_StopRun();
		return;
	}

	if (self.flags & #FL_ONGROUND)
	{
		if (self.jk_running)
			JK_StopRun();
		self.jk_ground = #TRUE;
		self.jk_dbl = #TRUE;
		self.jk_lastnorm = '0 0 0';
		if (self.jk_jumptime < time)
			self.jk_fresh = 0; // STAL: landed, or the jump didn't happen
		return;
	}

	// STAL: first frame up from a jump: half its height, from its speed
	if (self.jk_fresh == 1)
	{
		self.jk_fresh = 2;
		grav = cvar("sv_gravity");
		if (self.gravity > 0)
			grav = grav * self.gravity;
		if (grav > 0 && self.velocity_z > 0)
			self.jk_minz = self.jk_jumpz + self.velocity_z * self.velocity_z / (4 * grav);
		else
			self.jk_fresh = 0;
	}

	makevectors('0 1 0' * self.v_angle_y);
	fwd = v_forward;
	rgt = v_right;

	if (!self.jk_running)
	{
		if (self.jk_cool > time)
			return;
		if (!self.button2)
			return; // must hold jump
		vel = self.velocity;
		vel_z = 0;
		if (vel * fwd < #JK_MIN_FWD)
			return; // and be moving forward, keys or not (bunny hops)
		if (self.jk_fresh == 2)
		if (self.origin_z >= self.jk_jumpz)
		if (self.origin_z < self.jk_minz)
			return; // STAL: a jump must rise half its height first (falling below its start is fine)

		side = 0;
		if (JK_FindWall(rgt, #JK_WALL_DIST))
			side = 1;
		else if (JK_FindWall(rgt * -1, #JK_WALL_DIST))
			side = -1;
		if (!side)
			return;
		if (self.movement_y * side <= 0)
		if (infokey(world, "jumpkit_strafe") != "off")
			return; // and strafe into the wall, unless localinfo jumpkit_strafe off

		// author's climb fix: no run when facing into the wall
		dot = fwd * trace_plane_normal;
		if (dot < -#JK_FACE_DOT)
			return;
		// same-wall rule: touch the ground before running it again
		if (!self.jk_ground)
		{
			dot = trace_plane_normal * self.jk_lastnorm;
			if (dot > #JK_SAME_DOT)
				return;
		}
		JK_StartRun(trace_plane_normal, side);
	}

	if (!self.button2)
	{
		JK_LeaveWall(); // releasing jump kicks off the wall
		return;
	}
	if (self.jk_end <= time)
	{
		JK_StopRun(); // other exits just let go
		return;
	}

	if (JK_FindWall(self.jk_normal * -1, #JK_WALL_KEEP))
	{
		self.jk_normal = trace_plane_normal;
		self.jk_away = 0;
	}
	else
	{
		if (!self.jk_away)
			self.jk_away = time;
		if (time - self.jk_away > #JK_AWAY_TIME)
			JK_StopRun();
		return;
	}

	// strafing away from the wall lets go of it
	dot = rgt * self.jk_normal;
	if (self.movement_y * dot > 0)
		return;

	vel = self.velocity;
	vel = vel - self.jk_normal * (vel * self.jk_normal);
	if (self.movement_x >= 0) // holding back lets you slow and drop
	{
		along = fwd - self.jk_normal * (fwd * self.jk_normal);
		along_z = 0;
		if (vlen(along) > 0.1)
		{
			along = normalize(along);
			runspd = self.jk_runspd; // STAL: was at least maxspeed * 1.4
			vel = along * runspd;
		}
		if (vel_z < 0)
			vel_z = 0; // rise from the kick, then run level
	}
	self.velocity = vel - self.jk_normal * #JK_PULL;
};

// Called from PlayerJump in the air; TRUE if it used the jump for a double jump
float() JK_AirJump =
{
	if (!(self.flags & #FL_JUMPRELEASED))
		return #FALSE;
	if (!JK_CanRun())
		return #FALSE;
	if (self.jk_running || !self.jk_dbl)
		return #FALSE;

	self.velocity_z = #JK_JUMP;
	self.jk_dbl = #FALSE;
	self.flags = self.flags - (self.flags & #FL_JUMPRELEASED);
	JK_JumpSound();
	return #TRUE;
};

// Called from PlayerPostThink every frame: tilts the stand-in and the view
void() JK_PostThink =
{
	local entity body, wep;
	local float diff;

	if (self.jk_running)
	if (!JK_CanRun())
		JK_StopRun();

	body = self.jk_body;
	if (body)
	{
		if (self.modelindex != 0)
			JK_BodyRemove(); // something else changed the model
		else
		{
			setorigin(body, self.origin);
			body.angles_x = self.v_angle_x / -3;
			body.angles_y = self.v_angle_y;
			body.angles_z = self.jk_lean * (0 - self.jk_side);
			body.frame = self.frame;
			body.skin = self.skin;
			body.colormap = self.colormap;
			JK_BodyWeapon(body); // STAL: weapon changes mid-run
			wep = body.jk_wep;
			if (wep)
			{
				setorigin(wep, self.origin);
				wep.angles = body.angles;
				wep.frame = body.frame; // vwep models share player.mdl's frames
			}
		}
	}

	JK_TiltThink(); // STAL: ezQuake view tilt

	if (!#JK_VIEW_ROLL)
		return;

	// the engine zeroes angles_z before each move, so keep ours until sent
	if (self.jk_rollhold)
	{
		if (self.fixangle)
			self.angles_z = self.jk_roll;
		else
			self.jk_rollhold = #FALSE;
	}

	if (!self.jk_rolluse && !self.jk_roll)
		return;
	diff = fabs(self.v_angle_z - self.jk_roll);
	if (diff < 1)
	{
		if (!self.jk_roll)
			self.jk_rolluse = #FALSE;
		return;
	}
	if (self.fixangle || self.jk_rollnext > time)
		return;
	if (self.jk_rolltries >= 2)
		return; // the client doesn't send its roll back
	self.jk_rolltries = self.jk_rolltries + 1;

	// svc_setangle carries roll; clients keep it in their view angles
	self.angles = self.v_angle;
	self.angles_z = self.jk_roll;
	self.fixangle = #TRUE;
	self.jk_rollhold = #TRUE;
	self.jk_rolluse = #TRUE;
	self.jk_rollnext = time + #JK_ROLL_RESEND;
};
