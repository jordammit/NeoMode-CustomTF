/*=======================================================//
// megaslam.QC - Shaka-CustomTF 2009 (skillset neo) - 08/12/2026 //
=========================================================//
 Mega Slam job stuff.
 Tuning is in ofndefs.qc.
=========================================================*/

//======================================================================
// MEGA SLAM (profession)
// The skill key jumps straight up with the dice roll "Up, up and away!"
// boost added, the player hangs at the top for
// MEGASLAM_HOLD seconds, then falls under heavy gravity. On landing:
// MEGASLAM_DAMAGE (2 hand grenades) around them, and an airfist ring
// at the edge of the blast throws everyone just outside it outward.
// Both scale with the straight drop from the top of the jump: a full-height
// slam on open ground is 1x, a short drop less, a long one more (clamped to
// MEGASLAM_MULT_MIN..MAX). Hitting a ceiling keeps the player stuck there
// for up to MEGASLAM_CEILING_HOLD seconds, less the lower the ceiling.
//======================================================================

void() MegaSlamThink;
void() player_slamrise_begin;

// Starts the getting-up animation; the player can't move or attack meanwhile
void(entity p) MegaSlamRiseBegin =
{
	local entity oself;

	p.megaslam_state = 4;
	p.tfstate = p.tfstate | #TFSTATE_CANT_MOVE;
	TeamFortress_SetSpeed(p);
	if (p.attack_finished < time + #MEGASLAM_RISE_MAX)
		p.attack_finished = time + #MEGASLAM_RISE_MAX;

	oself = self;
	self = p;
	player_slamrise_begin();
	self = oself;
};

// Done getting up (called by the animation, or by the safety timer)
void(entity p) MegaSlamRiseEnd =
{
	if (p.megaslam_state != 4)
		return;

	p.megaslam_state = 0;
	p.tfstate = p.tfstate - (p.tfstate & #TFSTATE_CANT_MOVE);
	if (p.attack_finished <= time + #MEGASLAM_RISE_MAX) // only lift our own lock, not a longer delay
		p.attack_finished = time;

	if (p.health > 0)
	{
		TeamFortress_SetSpeed(p);
		p.think = player_stand1;
		p.nextthink = time + 0.1;
	}
};

// self = slam timer, after the landing
void() MegaSlamRiseTimeout =
{
	MegaSlamRiseEnd(self.owner);
	dremove(self);
};

// Skill key: jump straight into the slam (on the ground or in the air)
void() JobMegaSlam =
{
	if (self.megaslam_state)
		return; // already slamming

	if (self.waterlevel >= 2)
	{
		sprint(self, #PRINT_HIGH, "You can't Mega Slam in water!\n");
		self.job_finished = time + 0.5;
		return;
	}

	MegaSlamLaunch();
};

// self = player
void() MegaSlamLaunch =
{
	local entity timer;

	self.megaslam_state = 1;
	self.megaslam_oldgrav = self.gravity;
	// A normal jump (270) plus the boost; already rising faster keeps that speed
	if (self.velocity_z < #MEGASLAM_LAUNCH + 270)
		self.velocity_z = #MEGASLAM_LAUNCH + 270;
	if (self.flags & #FL_ONGROUND)
		self.flags = self.flags - #FL_ONGROUND;

	sound(self, #CHAN_AUTO, "weapons/agfire.wav", 1, #ATTN_NORM);

	timer = spawn();
	timer.classname = "megaslam_timer";
	timer.owner = self;
	timer.cnt = time + #MEGASLAM_TIMEOUT;
	timer.think = MegaSlamThink;
	timer.nextthink = time + 0.05;

	self.job_finished = time + #MEGASLAM_TIMEOUT; // no re-arming mid-air
};

// Puts gravity and movement back (also used when the slam is cut short)
void(entity p) MegaSlamReset =
{
	local float washolding;

	washolding = #FALSE;
	if (p.megaslam_state == 2)
		washolding = #TRUE;

	p.megaslam_state = 0;

	if (p.megaslam_oldgrav)
		p.gravity = p.megaslam_oldgrav;
	else
		p.gravity = 1;

	if (washolding)
	{
		p.tfstate = p.tfstate - (p.tfstate & #TFSTATE_CANT_MOVE);
		if (p.health > 0)
			TeamFortress_SetSpeed(p);
	}
};

void(entity p, float mult) MegaSlamImpact =
{
	local entity head, oself;
	local vector org, delta;
	local float dist, points, i, pushrange, percent, spd, ok;

	org = p.origin;

	// Blast: full damage at the center, half at the edge
	deathmsg = #DMSG_MEGASLAM;
	head = findradius(org, #MEGASLAM_RADIUS);
	while (head)
	{
		if (head != p)
		if (head.takedamage)
		{
			ok = CanDamage(head, p);
			if (ok)
			{
				dist = vlen(head.origin - org);
				points = #MEGASLAM_DAMAGE * mult * (1 - 0.5 * dist / #MEGASLAM_RADIUS);
				if (points > 0)
					TF_T_Damage(head, p, p, points, #TF_TD_NOTTEAM, #TF_TD_EXPLOSION);
			}
		}
		head = head.chain;
	}

	WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_BROADCAST, #TE_EXPLOSION);
	WriteCoord (#MSG_BROADCAST, org_x);
	WriteCoord (#MSG_BROADCAST, org_y);
	WriteCoord (#MSG_BROADCAST, org_z);
	multicast (org, #MULTICAST_PHS);

	// Airfist ring: everyone just outside the blast is thrown outward.
	// canairpush() decides what can be pushed and skips teammates (it reads self).
	pushrange = #MEGASLAM_RADIUS + #MEGASLAM_PUSH_RANGE;
	oself = self;
	self = p;

	head = findradius(org, pushrange);
	while (head)
	{
		dist = vlen(head.origin - org);

		if (head != p)
		if (dist >= #MEGASLAM_RADIUS)
		if (head.movetype != #MOVETYPE_NONE)
		if (head.movetype != #MOVETYPE_PUSH)
		if (head.movetype != #MOVETYPE_NOCLIP)
		if (!(head.classname == "player" && head.health <= 0))
		{
			ok = CanDamage(head, p);
			if (ok)
				ok = canairpush(head);

			if (ok)
			{
				percent = (pushrange - dist) / #MEGASLAM_PUSH_RANGE; // 1 at the ring, 0 at the outer edge
				delta = head.origin - org;
				delta_z = 0;
				delta = normalize(delta);
				delta_z = 0.35; // lift them a bit, like airfist does
				delta = normalize(delta);

				if (head.movetype == #MOVETYPE_FLYMISSILE)
				{
					spd = vlen(head.velocity);
					head.velocity = delta * spd;
					head.angles = vectoangles(head.velocity);
					if (head.classname == "rocket" || head.classname == "grenade" || head.classname == "spike")
					{
						head.owner = p; // as airfist does: reflected missiles belong to the slammer
						if (head.classname == "rocket")
						{
							head.nextthink = time + 5;
							head.think = SUB_Remove;
						}
					}
				}
				else
				{
					if (head.flags & #FL_ONGROUND)
						head.flags = head.flags - #FL_ONGROUND;
					head.velocity = head.velocity + delta * (#MEGASLAM_PUSH * percent * mult);
					if (head.classname == "player")
						makeImmune(head, time + 3);
				}
			}
		}
		head = head.chain;
	}

	self = oself;

	// Eight airfist blasts at the edge of the blast, pointing outward
	i = 0;
	while (i < 8)
	{
		makevectors('0 1 0' * (i * 45));
		SpawnSprite(1, #SPRITE_ABLAST, org + v_forward * #MEGASLAM_RADIUS, v_forward * 300, 0, 0.1);
		i = i + 1;
	}

	sound(p, #CHAN_AUTO, "weapons/r_exp3.wav", 1, #ATTN_NORM);
	sound(p, #CHAN_AUTO, "weapons/agfire.wav", 1, #ATTN_NORM);
};

// self = timer, owner = player
void() MegaSlamThink =
{
	local entity p;
	local float fallh, fullh, frac, holdt, sgrav;

	p = self.owner;

	if (!p.is_connected || p.health <= 0 || !p.megaslam_state || time > self.cnt)
	{
		MegaSlamReset(p);
		dremove(self);
		return;
	}

	if (p.megaslam_state == 1) // rising: hang at the top
	{
		if (p.velocity_z <= 0)
		{
			p.megaslam_state = 2;

			// The straight drop from here sets the slam's multiplier (kept in self.dmg)
			traceline(p.origin, p.origin - '0 0 4096', #TL_ANY_SOLID, p);
			fallh = p.origin_z + p.mins_z - trace_endpos_z;
			if (fallh < 0)
				fallh = 0;

			// Height of a slam on open ground: jump (270) + launch boost, under sv_gravity
			sgrav = cvar("sv_gravity");
			if (sgrav <= 0)
				sgrav = 800;
			fullh = (#MEGASLAM_LAUNCH + 270) * (#MEGASLAM_LAUNCH + 270) / (2 * sgrav);

			frac = fallh / fullh;
			self.dmg = frac;
			if (self.dmg < #MEGASLAM_MULT_MIN)
				self.dmg = #MEGASLAM_MULT_MIN;
			if (self.dmg > #MEGASLAM_MULT_MAX)
				self.dmg = #MEGASLAM_MULT_MAX;

			// Head against a ceiling: stuck up there for a while, less for low ceilings
			holdt = #MEGASLAM_HOLD;
			traceline(p.origin, p.origin + '0 0 1' * (p.maxs_z + 8), #TL_ANY_SOLID, p);
			if (trace_fraction < 1)
			{
				if (frac > 1)
					frac = 1;
				holdt = #MEGASLAM_HOLD + (#MEGASLAM_CEILING_HOLD - #MEGASLAM_HOLD) * frac;
			}
			self.ltime = time + holdt;
			p.gravity = 0.001;
			p.velocity = '0 0 0';
			p.tfstate = p.tfstate | #TFSTATE_CANT_MOVE;
			TeamFortress_SetSpeed(p);
		}
	}
	else if (p.megaslam_state == 2) // holding
	{
		p.velocity = '0 0 0';
		if (time >= self.ltime)
		{
			p.megaslam_state = 3;
			p.tfstate = p.tfstate - (p.tfstate & #TFSTATE_CANT_MOVE);
			TeamFortress_SetSpeed(p);
			p.gravity = #MEGASLAM_GRAVITY;
			p.velocity_z = 0 - #MEGASLAM_DROP;
		}
	}
	else // 3: slamming down
	{
		if ((p.flags & #FL_ONGROUND) || (p.waterlevel >= 2))
		{
			MegaSlamImpact(p, self.dmg);
			MegaSlamReset(p);

			// Cooldown by the size of the slam
			if (self.dmg >= #MEGASLAM_TIER_BIG)
				p.job_finished = time + #MEGASLAM_COOLDOWN_BIG;
			else if (self.dmg >= #MEGASLAM_TIER_MID)
				p.job_finished = time + #MEGASLAM_COOLDOWN_MID;
			else
				p.job_finished = time + #MEGASLAM_COOLDOWN_SHORT;

			// Get back up: a death animation in reverse (player.qc). This
			// timer stays as the safety net that always unfreezes them.
			if (p.health > 0)
			{
				MegaSlamRiseBegin(p);
				self.think = MegaSlamRiseTimeout;
				self.nextthink = time + #MEGASLAM_RISE_MAX;
				return;
			}

			dremove(self);
			return;
		}
	}

	self.nextthink = time + 0.05;
};
