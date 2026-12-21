/*=======================================================//
// deflector.QC - Shaka-CustomTF 2009 (skillset neo) - 08/12/2026 //
=========================================================//
 Deflector job stuff.
 Gunfire is reflected from TF_T_Damage (combat.qc).
 Tuning is in ofndefs.qc.
=========================================================*/

//======================================================================
// DEFLECTOR (profession)
// skill raises an invisible half-circle shield in front of the player
// for DEFLECT_TIME seconds; they can't move meanwhile. The shield is an
// arc of trigger segments (collision boxes can't be curved): rockets,
// nails and grenades that enter it are thrown back at the enemy the
// player is facing, with mild homing. Hitscan shots don't touch
// triggers, so gunfire that hits the player from the front is
// reflected in TF_T_Damage (combat.qc) via DeflectorReflectShot.
// Caught shots are held until the shield drops, then all sent back
//======================================================================

void() DeflectorThink;
void() DeflectorEnd;
void() DeflectorSegTouch;
void() DeflectorHomingThink;
void(entity p, entity proj, float pspeed) DeflectorRedirect;
void(entity targ, float damage) DeflectorHoldShot;

// Enemy closest to p's aim, inside DEFLECT_CONE and in sight
entity(entity p) DeflectorFindTarget =
{
	local entity e, best, oself;
	local vector dir;
	local float dot, bestdot, cand, vis;

	makevectors(p.v_angle);
	best = world;
	bestdot = #DEFLECT_CONE;

	oself = self;
	self = p; // visible() looks from self

	e = findradius(p.origin, #DEFLECT_RANGE);
	while (e)
	{
		cand = #FALSE;
		if (e != p)
		if (e.takedamage)
		if (e.health > 0)
		{
			if (e.classname == "player")
				cand = #TRUE;
			else if (e.flags & #FL_MONSTER)
				cand = #TRUE;
			else
				cand = IsBuilding(e);
		}

		if (cand)
		{
			cand = Teammate(p, e);
			if (!cand)
			{
				dir = normalize(e.origin - p.origin);
				dot = dir * v_forward;
				if (dot > bestdot)
				{
					vis = visible(e);
					if (vis)
					{
						bestdot = dot;
						best = e;
					}
				}
			}
		}

		e = e.chain;
	}

	self = oself;
	return best;
};

void() JobDeflector =
{
	local entity seg, timer, glow;
	local float i, yaw;

	if (HasJobAndBits(self, #JOB_DEFLECTOR, #JOB_ACTIVE))
		return;

	SetBitflagOnJob(self, #JOB_DEFLECTOR, #JOB_ACTIVE, #TRUE);
	self.deflect_dmg = 0;
	self.deflect_shots = 0;
	self.tfstate = self.tfstate | #TFSTATE_CANT_MOVE;
	TeamFortress_SetSpeed(self);

	yaw = self.v_angle_y;
	makevectors('0 1 0' * yaw);
	self.deflect_dir = v_forward;

	// Five segments from 80 degrees left to 80 degrees right
	i = 0;
	while (i < 5)
	{
		makevectors('0 1 0' * (yaw - 80 + i * 40));
		seg = spawn();
		seg.classname = "deflector_seg";
		seg.owner = self;
		seg.solid = #SOLID_TRIGGER;
		seg.movetype = #MOVETYPE_NONE;
		seg.touch = DeflectorSegTouch;
		setsize(seg, '-20 -20 -24', '20 20 40');
		setorigin(seg, self.origin + v_forward * #DEFLECT_RADIUS);

		// a wall on the bubble that enemy players can't walk through
		seg = spawn();
		seg.classname = "deflector_wall";
		seg.owner = self;
		seg.solid = #SOLID_NOT; // solid only while an enemy moves (DeflectorWallsSolid)
		seg.movetype = #MOVETYPE_NONE;
		seg.takedamage = #DAMAGE_YES; // its hits go to DeflectorWallHit
		seg.health = 9999;
		setsize(seg, '-8 -8 -24', '8 8 40');
		setorigin(seg, self.origin + v_forward * 40);
		i = i + 1;
	}
	deflector_walls = deflector_walls + 1;

	timer = spawn();
	timer.classname = "deflector_timer";
	timer.owner = self;
	timer.ltime = time + #DEFLECT_TIME;
	timer.think = DeflectorThink;
	timer.nextthink = time + 0.1;

	// bubble and purple glow while the shield is up, own entity so Neo's blue stays
	glow = spawn();
	glow.classname = "deflector_glow";
	glow.owner = self;
	setmodel(glow, "progs/bubble.mdl"); // loops its own animation
	setorigin(glow, self.origin);
	glow.angles = '0 1 0' * yaw; // the arc faces the shield's way
	glow.effects = #EF_PURPLE;
	timer.enemy = glow;

	SetSpecificJobFinished(self, #JOB_DEFLECTOR, time + #DEFLECT_TIME + 0.5);
	sprint(self, #PRINT_HIGH, "Deflector up!\n");
	sound(self, #CHAN_AUTO, "weapons/tink1.wav", 1, #ATTN_NORM);
};

// self = timer, owner = player
void() DeflectorThink =
{
	local entity p;

	p = self.owner;

	if (!p.is_connected || p.health <= 0 || !(HasJobAndBits(p, #JOB_DEFLECTOR, #JOB_ACTIVE)) || time >= self.ltime)
	{
		DeflectorEnd();
		return;
	}

	setorigin(self.enemy, p.origin); // the glow stays on the player

	self.nextthink = time + 0.1;
};

// lets go of one held projectile, back at the enemy p faces
void(entity p, entity proj) DeflectorRelease =
{
	proj.deflect_holder = world;

	if (!p.is_connected)
	{
		dremove(proj);
		return;
	}

	proj.movetype = proj.deflect_mtype;
	proj.solid = proj.deflect_solid;
	proj.think = proj.deflect_think;
	if (proj.deflect_left > 0)
		proj.nextthink = time + proj.deflect_left;
	if (proj.classname == "hiplaser")
		proj.attack_finished = time + 3.5; // laser cannon bolts get a fresh life, as at launch

	DeflectorRedirect(p, proj, proj.deflect_speed);
};

// sends all the held gunfire back as one shot
void(entity p) DeflectorFireShots =
{
	local entity tgt;
	local vector src, dir;
	local float n;

	if (p.deflect_dmg <= 0 || !p.is_connected)
		return;

	tgt = DeflectorFindTarget(p);
	src = p.origin + '0 0 16';

	if (tgt)
		dir = normalize(tgt.origin - src);
	else
	{
		makevectors(p.v_angle);
		dir = v_forward;
	}

	traceline(src, src + dir * #DEFLECT_RANGE, #TL_ANY_SOLID, p);

	n = p.deflect_shots * 3;
	if (n > 40)
		n = 40;

	WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
	WriteByte (#MSG_MULTICAST, n);
	WriteCoord (#MSG_BROADCAST, trace_endpos_x);
	WriteCoord (#MSG_BROADCAST, trace_endpos_y);
	WriteCoord (#MSG_BROADCAST, trace_endpos_z);
	multicast (trace_endpos, #MULTICAST_PVS);

	sound(p, #CHAN_AUTO, "weapons/ric1.wav", 1, #ATTN_NORM);

	if (trace_ent.takedamage)
	{
		deathmsg = p.deflect_dmsg;
		deflector_busy = #TRUE;
		TF_T_Damage(trace_ent, p, p, p.deflect_dmg, #TF_TD_NOTTEAM, #TF_TD_SHOT);
		deflector_busy = #FALSE;
	}
};

// Takes the shield down (self = timer)
void() DeflectorEnd =
{
	local entity p, e, next;

	p = self.owner;

	// the shield drops: everything it held goes back
	e = nextent(world);
	while (e)
	{
		next = nextent(e);
		if (e.deflect_holder == p)
			DeflectorRelease(p, e);
		e = next;
	}

	DeflectorFireShots(p);
	p.deflect_dmg = 0;
	p.deflect_shots = 0;

	if (self.enemy)
		dremove(self.enemy); // the glow

	e = find(world, classname, "deflector_seg");
	while (e)
	{
		next = find(e, classname, "deflector_seg");
		if (e.owner == p)
			dremove(e);
		e = next;
	}

	e = find(world, classname, "deflector_wall");
	while (e)
	{
		next = find(e, classname, "deflector_wall");
		if (e.owner == p)
			dremove(e);
		e = next;
	}
	deflector_walls = deflector_walls - 1;
	if (deflector_walls < 0)
		deflector_walls = 0;

	if (HasJobAndActive(p, #JOB_DEFLECTOR))
	{
		SetBitflagOnJob(p, #JOB_DEFLECTOR, #JOB_ACTIVE, #FALSE);
		p.tfstate = p.tfstate - (p.tfstate & #TFSTATE_CANT_MOVE);
		if (p.health > 0)
		{
			TeamFortress_SetSpeed(p);
			SetSpecificJobFinished(p, #JOB_DEFLECTOR, time + #DEFLECT_COOLDOWN);
			sprint(p, #PRINT_HIGH, "Deflector down.\n");
		}
	}

	dremove(self);
};

// Sends a projectile back toward the enemy p is facing
void(entity p, entity proj, float pspeed) DeflectorRedirect = // speed passed in, held ones stand still
{
	local entity tgt, h;
	local vector dir;

	tgt = DeflectorFindTarget(p);

	if (pspeed < 400)
		pspeed = 400;

	if (tgt)
		dir = normalize(tgt.origin - proj.origin);
	else
	{
		makevectors(p.v_angle);
		dir = v_forward;
	}

	proj.velocity = dir * pspeed;
	if (proj.movetype == #MOVETYPE_BOUNCE)
		proj.velocity_z = proj.velocity_z + 200; // lob grenades a little
	proj.angles = vectoangles(proj.velocity);
	proj.owner = p; // credit, and the deflector can't be hit by it
	if (proj.classname == "hiplaser")
	{
		proj.neworigin = proj.velocity; //  its think puts this velocity back
		proj.demon_one = p; // its credit
	}

	if (proj.classname == "rocket") // as airfist does for reflected rockets
	{
		proj.nextthink = time + 5;
		proj.think = SUB_Remove;
	}

	sound(proj, #CHAN_AUTO, "weapons/tink1.wav", 1, #ATTN_NORM);

	// Mild heat-seeking for missiles that fly straight
	if (tgt)
	if (proj.movetype == #MOVETYPE_FLYMISSILE || proj.movetype == #MOVETYPE_FLY)
	{
		h = spawn();
		h.classname = "deflector_homing";
		h.owner = proj;
		h.enemy = tgt;
		h.aiment = p;
		h.cnt = time + #DEFLECT_HOMING_TIME;
		h.think = DeflectorHomingThink;
		h.nextthink = time + 0.1;
	}
};

// self = homing timer, owner = projectile, enemy = target, aiment = deflector
void() DeflectorHomingThink =
{
	local entity proj, tgt;
	local vector cur, want, dir;
	local float pspeed;

	proj = self.owner;
	tgt = self.enemy;

	// Stop if the projectile is gone (freed entities lose their model) or changed hands
	if (!proj.modelindex || proj.owner != self.aiment || time > self.cnt || tgt.health <= 0)
	{
		dremove(self);
		return;
	}

	pspeed = vlen(proj.velocity);
	if (pspeed <= 0)
	{
		dremove(self);
		return;
	}

	cur = normalize(proj.velocity);
	want = normalize(tgt.origin - proj.origin);
	dir = normalize(cur * (1 - #DEFLECT_HOMING) + want * #DEFLECT_HOMING);
	proj.velocity = dir * pspeed;
	proj.angles = vectoangles(proj.velocity);
	if (proj.classname == "hiplaser")
		proj.neworigin = proj.velocity; // or the laser's think undoes the steering

	self.nextthink = time + 0.1;
};

// self = shield segment, other = whatever entered it
void() DeflectorSegTouch =
{
	local entity p, shooter;
	local float mate, bld;

	p = self.owner;

	if (!(HasJobAndBits(p, #JOB_DEFLECTOR, #JOB_ACTIVE)))
		return;
	if (other.classname == "player")
		return;

	// Only things that fly: rockets, nails, grenades and the like
	if (other.movetype != #MOVETYPE_FLYMISSILE)
	if (other.movetype != #MOVETYPE_FLY)
	if (other.movetype != #MOVETYPE_BOUNCE)
	if (other.movetype != #MOVETYPE_BOUNCEMISSILE)
		return;

	if (!other.touch)
		return;
	shooter = other.owner;
	if (other.classname == "hiplaser")
		shooter = other.demon_one; // a laser bolt drops its owner when it bounces
	if (shooter == p || shooter == world)
		return;
	if (other.flags & #FL_MONSTER) // flying summons aren't projectiles
		return;
	if (other.classname == "gib")
		return;

	bld = IsBuilding(other);
	if (bld)
		return;

	mate = Teammate(p, shooter);
	if (mate)
		return;

	// held in the air, paused, until the shield drops
	other.deflect_holder = p;
	other.deflect_speed = vlen(other.velocity);
	other.deflect_mtype = other.movetype;
	other.deflect_solid = other.solid;
	other.deflect_think = other.think;
	other.deflect_left = 0;
	if (other.nextthink > 0)
		other.deflect_left = other.nextthink - time;

	other.owner = p; // credit goes to the deflector
	other.movetype = #MOVETYPE_NONE;
	other.solid = #SOLID_NOT;
	other.velocity = '0 0 0';
	other.avelocity = '0 0 0';
	other.nextthink = 0;

	sound(other, #CHAN_AUTO, "weapons/tink1.wav", 1, #ATTN_NORM);
};

// Hitscan from the front: called from TF_T_Damage. Returns TRUE if the
// shot was reflected (no damage to the deflector).
float(entity targ, entity inflictor, entity attacker, float damage) DeflectorReflectShot =
{
	local vector dir;
	local float mate;

	if (deflector_busy)
		return #FALSE; // a reflected shot hitting another deflector just lands
	if (attacker == targ)
		return #FALSE;
	if (attacker == world)
		return #FALSE; //  water discharges and the like aren't from the front

	if (attacker.classname == "player")
	{
		mate = Teammate(targ, attacker);
		if (mate)
			return #FALSE;
	}

	dir = normalize(attacker.origin - targ.origin);
	if (dir * targ.deflect_dir < 0.2)
		return #FALSE; // not from the front

	DeflectorHoldShot(targ, damage);
	return #TRUE;
};

// a fast missile can pass the shield arc between two frames and hit the
// Deflector itself: from the front, its hit is held like gunfire.
float(entity targ, entity inflictor, entity attacker, float damage) DeflectorCatchMissile =
{
	local vector dir;
	local float mate;

	if (deflector_busy)
		return #FALSE;
	if (attacker == targ)
		return #FALSE;

	if (inflictor.movetype != #MOVETYPE_FLYMISSILE)
	if (inflictor.movetype != #MOVETYPE_FLY)
	if (inflictor.movetype != #MOVETYPE_BOUNCE)
	if (inflictor.movetype != #MOVETYPE_BOUNCEMISSILE)
		return #FALSE;

	if (attacker.classname == "player")
	{
		mate = Teammate(targ, attacker);
		if (mate)
			return #FALSE;
	}

	dir = inflictor.velocity;
	if (dir == '0 0 0')
		dir = targ.origin - attacker.origin;
	dir = normalize(dir);
	if (dir * targ.deflect_dir > -0.2)
		return #FALSE; // not flying at the front

	DeflectorHoldShot(targ, damage);
	return #TRUE;
};

// held on the shield, sent back when it drops (DeflectorFireShots)
void(entity targ, float damage) DeflectorHoldShot =
{
	local vector src;

	targ.deflect_dmg = targ.deflect_dmg + damage;
	targ.deflect_shots = targ.deflect_shots + 1;
	targ.deflect_dmsg = deathmsg;

	src = targ.origin + targ.deflect_dir * #DEFLECT_RADIUS + '0 0 16';

	WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
	WriteByte (#MSG_MULTICAST, 3);
	WriteCoord (#MSG_BROADCAST, src_x);
	WriteCoord (#MSG_BROADCAST, src_y);
	WriteCoord (#MSG_BROADCAST, src_z);
	multicast (src, #MULTICAST_PVS);

	sound(targ, #CHAN_AUTO, "weapons/ric1.wav", 1, #ATTN_NORM);
};

// the shield's front walls are solid for one enemy player's move at a time,
// so missiles, gunfire and the Deflector's own shots never meet them
void(float on) DeflectorWallsSolid =
{
	local entity w;
	local float mate, apart, want;

	if (deflector_walls <= 0)
		return;

	w = find(world, classname, "deflector_wall");
	while (w)
	{
		want = #SOLID_NOT;
		if (on)
		if (w.owner != self)
		{
			mate = Teammate(w.owner, self);
			if (!mate)
			{
				// never solid around someone already inside it
				apart = #FALSE;
				if (self.origin_x + self.mins_x >= w.origin_x + w.maxs_x) apart = #TRUE;
				if (self.origin_x + self.maxs_x <= w.origin_x + w.mins_x) apart = #TRUE;
				if (self.origin_y + self.mins_y >= w.origin_y + w.maxs_y) apart = #TRUE;
				if (self.origin_y + self.maxs_y <= w.origin_y + w.mins_y) apart = #TRUE;
				if (self.origin_z + self.mins_z >= w.origin_z + w.maxs_z) apart = #TRUE;
				if (self.origin_z + self.maxs_z <= w.origin_z + w.mins_z) apart = #TRUE;
				if (apart)
					want = #SOLID_BBOX;
			}
		}

		if (w.solid != want)
		{
			w.solid = want;
			setorigin(w, w.origin); // relink with the new solid
		}

		w = find(w, classname, "deflector_wall");
	}
};

// a melee hit on the front walls is held like gunfire
void(entity wall, entity attacker, float damage, float atype) DeflectorWallHit =
{
	local entity p;
	local float mate;

	p = wall.owner;

	if (!(HasJobAndBits(p, #JOB_DEFLECTOR, #JOB_ACTIVE)))
		return;
	if (deflector_busy)
		return;
	if (attacker == p || attacker == world)
		return;
	if (atype != #TF_TD_SHOT)
	if (atype != #TF_TD_NAIL)
	if (atype != #TF_TD_MELEE)
	if (atype != #TF_TD_ELECTRICITY)
		return;

	if (attacker.classname == "player")
	{
		mate = Teammate(p, attacker);
		if (mate)
			return;
	}

	DeflectorHoldShot(p, damage);
};
