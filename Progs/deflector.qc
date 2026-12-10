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
//======================================================================

void() DeflectorThink;
void() DeflectorEnd;
void() DeflectorSegTouch;
void() DeflectorHomingThink;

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
	local entity seg, timer;
	local float i, yaw;

	if (HasJobAndBits(self, #JOB_DEFLECTOR, #JOB_ACTIVE))
		return;

	SetBitflagOnJob(self, #JOB_DEFLECTOR, #JOB_ACTIVE, #TRUE);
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
		i = i + 1;
	}

	timer = spawn();
	timer.classname = "deflector_timer";
	timer.owner = self;
	timer.ltime = time + #DEFLECT_TIME;
	timer.think = DeflectorThink;
	timer.nextthink = time + 0.1;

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

	self.nextthink = time + 0.1;
};

// Takes the shield down (self = timer)
void() DeflectorEnd =
{
	local entity p, e, next;

	p = self.owner;

	e = find(world, classname, "deflector_seg");
	while (e)
	{
		next = find(e, classname, "deflector_seg");
		if (e.owner == p)
			dremove(e);
		e = next;
	}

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
void(entity p, entity proj) DeflectorRedirect =
{
	local entity tgt, h;
	local vector dir;
	local float pspeed;

	tgt = DeflectorFindTarget(p);

	pspeed = vlen(proj.velocity);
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

	self.nextthink = time + 0.1;
};

// self = shield segment, other = whatever entered it
void() DeflectorSegTouch =
{
	local entity p;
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
	if (other.owner == p || other.owner == world)
		return;
	if (other.flags & #FL_MONSTER) // flying summons aren't projectiles
		return;
	if (other.classname == "gib")
		return;

	bld = IsBuilding(other);
	if (bld)
		return;

	mate = Teammate(p, other.owner);
	if (mate)
		return;

	DeflectorRedirect(p, other);
};

// Hitscan from the front: called from TF_T_Damage. Returns TRUE if the
// shot was reflected (no damage to the deflector).
float(entity targ, entity inflictor, entity attacker, float damage) DeflectorReflectShot =
{
	local entity tgt;
	local vector src, dir;
	local float mate;

	if (deflector_busy)
		return #FALSE; // a reflected shot hitting another deflector just lands
	if (attacker == targ)
		return #FALSE;

	if (attacker.classname == "player")
	{
		mate = Teammate(targ, attacker);
		if (mate)
			return #FALSE;
	}

	dir = normalize(attacker.origin - targ.origin);
	if (dir * targ.deflect_dir < 0.2)
		return #FALSE; // not from the front

	tgt = DeflectorFindTarget(targ);
	src = targ.origin + '0 0 16';

	if (tgt)
		dir = normalize(tgt.origin - src);
	else
	{
		makevectors(targ.v_angle);
		dir = v_forward;
	}

	traceline(src, src + dir * #DEFLECT_RANGE, #TL_ANY_SOLID, targ);

	WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
	WriteByte (#MSG_MULTICAST, 3);
	WriteCoord (#MSG_BROADCAST, trace_endpos_x);
	WriteCoord (#MSG_BROADCAST, trace_endpos_y);
	WriteCoord (#MSG_BROADCAST, trace_endpos_z);
	multicast (trace_endpos, #MULTICAST_PVS);

	sound(targ, #CHAN_AUTO, "weapons/ric1.wav", 1, #ATTN_NORM);

	if (trace_ent.takedamage)
	{
		deflector_busy = #TRUE;
		TF_T_Damage(trace_ent, targ, targ, damage, #TF_TD_NOTTEAM, #TF_TD_SHOT);
		deflector_busy = #FALSE;
	}

	return #TRUE;
};
