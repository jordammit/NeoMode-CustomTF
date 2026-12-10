/*=======================================================//
// cannibal.QC - Shaka-CustomTF 2009 (skillset neo) - 08/12/2026 //
=========================================================//
 Cannibal "Gorge" job stuff, ported from prozac-customtf-mod.
 Neo only: classic keeps the passive Cannibal proficiency (player.qc).
 Tuning is in ofndefs.qc.
=========================================================*/

//==========================================================================
// Cannibal profession "Gorge" (skillset neo)
// Ported from prozac-customtf-mod (JOBS.QC, May 2022 / November 2026) onto
// the single-profession system: job slot calls become self.job / job_finished,
// and the level and corpse count live in .cannibal_level / .cannibal_eaten.
// Hit skill next to a corpse: you can't move while eating, each bite heals
// past max health up to CannibalMaxHP(), and every CANNIBAL_LEVELUP corpses
// raises that cap. Tuning is in ofndefs.qc.
//==========================================================================

void() CannibalEnd;
void() CannibalThink;

// Nearest visible corpse (players still on their corpse, body queue, monster corpses)
entity() CannibalFindCorpse =
{
	local entity te, nearest;
	local float dist, dist_closest;

	dist_closest = 8192;
	nearest = world;
	te = find(world, #corpseflag, #STRFLAG_CORPSE);

	while (te)
	{
		dist = vlen(self.origin - te.origin);

		if (dist < dist_closest)
		if (te != self)
		if (te.modelindex != modelindex_null)
		if (visible(te))
		{
			dist_closest = dist;
			nearest = te;
		}

		te = find(te, #corpseflag, #STRFLAG_CORPSE);
	}

	return nearest;
};

float(entity p) CannibalMaxHP =
{
	return #CANNIBAL_MAXHP_START + (#CANNIBAL_MAXHP_END - #CANNIBAL_MAXHP_START) * (p.cannibal_level / #CANNIBAL_LEVELS);
};

string(float monstertype) CannibalMonsterName =
{
	if (monstertype == #MONSTER_SCRAG)
		return "scrag";
	if (monstertype == #MONSTER_SHAMBLER)
		return "shambler";
	if (monstertype == #MONSTER_DEMON)
		return "fiend";
	if (monstertype == #MONSTER_ARMY)
		return "army soldier";
	if (monstertype == #MONSTER_FISH)
		return "piranha";
	if (monstertype == #MONSTER_GREMLIN)
		return "gremlin";

	return "monster";
};

// Player used the skill key (self = player)
void() JobCannibal =
{
	local entity corpse, te;
	local string st, st2;

	if (HasJobAndBits(self, #JOB_CANNIBAL, #JOB_ACTIVE))
		return;

	corpse = CannibalFindCorpse();

	if (!corpse)
	{
		sprint(self, #PRINT_HIGH, "There are no corpses around!\n");
		SetSpecificJobFinished(self, #JOB_CANNIBAL, time + 1.5);
		return;
	}

	if (vlen(self.origin - corpse.origin) > #CANNIBAL_DIST)
	{
		sprint(self, #PRINT_HIGH, "Need to be closer to a corpse!\n");
		SetSpecificJobFinished(self, #JOB_CANNIBAL, time + 1);
		return;
	}

	// Only one meal at a time (e.g. an old timer still running after a respawn)
	te = find(world, classname, "timer");
	while (te)
	{
		if (te.netname == "cannibal")
		if (te.owner == self)
			te.owner = world; // its next think sees no owner and removes itself

		te = find(te, classname, "timer");
	}

	self.tfstate = self.tfstate | #TFSTATE_CANT_MOVE;
	SetBitflagOnJob(self, #JOB_CANNIBAL, #JOB_ACTIVE, #TRUE);
	TeamFortress_SetSpeed(self);

	st2 = "enemy ";
	if (self.team_no)
	if (corpse.team_no == self.team_no)
		st2 = "friendly ";

	if (corpse.classname == "monster_corpse")
	{
		// Don't let it fade away mid-meal
		if (corpse.nextthink < time + 15)
			corpse.nextthink = time + 15;

		st = CannibalMonsterName(corpse.#monster_type);
		sprint(self, #PRINT_HIGH, "Yummy! This is a nice ", st2);
		sprint(self, #PRINT_HIGH, st, " to eat!\n");
	}
	else if (corpse.classname == "player") // still on their corpse
	{
		sprint(self, #PRINT_HIGH, "Yummy! This is a nice ", st2);
		sprint(self, #PRINT_HIGH, corpse.netname, " to eat!\n");
	}
	else // body queue
	{
		corpse.ltime = time; // newest entry, so the queue doesn't recycle it mid-meal
		sprint(self, #PRINT_HIGH, "Yummy! This is a nice ", st2);
		sprint(self, #PRINT_HIGH, "corpse to eat!\n");
	}

	te = spawn();
	te.classname = "timer";
	te.netname = "cannibal";
	te.owner = self;
	te.enemy = corpse;
	te.think = CannibalThink;
	te.nextthink = time + #CANNIBAL_EATRATE_MIN + (#CANNIBAL_EATRATE_MAX - #CANNIBAL_EATRATE_MIN) * random();
};

// One bite (self = timer, owner = cannibal, enemy = corpse)
void() CannibalThink =
{
	local entity p, corpse;
	local float eaten, teammate, maxhp, oldhp, levelup;
	local string kind, victim, mname, st;

	p = self.owner;
	corpse = self.enemy;

	if (!p)
	{
		dremove(self);
		return;
	}
	if (!p.is_connected || p.health <= 0)
	{
		CannibalEnd();
		return;
	}
	if (!HasJobAndActive(p, #JOB_CANNIBAL))
	{
		CannibalEnd();
		return;
	}
	if (!corpse)
	{
		CannibalEnd();
		return;
	}
	if (corpse.#corpse_HP <= 0 || corpse.modelindex == modelindex_null)
	{
		CannibalEnd();
		return;
	}
	if (corpse.classname == "player")
	if (corpse.health > 0) // respawned without leaving a body
	{
		CannibalEnd();
		return;
	}
	if (vlen(p.origin - corpse.origin) > #CANNIBAL_DIST)
	{
		CannibalEnd();
		return;
	}

	// Remember what it was: a finished monster corpse is removed by DamageCorpse
	teammate = #FALSE;
	if (p.team_no)
	if (corpse.team_no == p.team_no)
		teammate = #TRUE;
	kind = corpse.classname;
	victim = corpse.netname;
	if (kind == "monster_corpse")
		mname = CannibalMonsterName(corpse.#monster_type);

	eaten = #FALSE;
	if (corpse.#corpse_HP <= #CANNIBAL_EATPASS_DMG)
		eaten = #TRUE;

	cannibal_eating = #TRUE;
	DamageCorpse(corpse, #CANNIBAL_EATPASS_DMG, corpse.origin, p, #TRUE);
	cannibal_eating = #FALSE;

	if (random() < 0.5)
		sound(p, #CHAN_AUTO, "demon/dhit2.wav", 0.7, #ATTN_NORM);
	else
		sound(p, #CHAN_AUTO, "shambler/smack.wav", 0.7, #ATTN_NORM);

	// Heal, past max_health up to the Gorge cap
	maxhp = CannibalMaxHP(p);
	oldhp = p.health;
	if (oldhp < maxhp)
	{
		p.health = p.health + #CANNIBAL_EATPASS_HEAL;
		if (p.health > maxhp)
			p.health = maxhp;

		if (p.health > p.max_health)
		{
			if (random() < 0.5)
				sound(p, #CHAN_AUTO, "items/r_item1.wav", 0.25, #ATTN_NORM);
			else
				sound(p, #CHAN_AUTO, "items/r_item2.wav", 0.25, #ATTN_NORM);
		}
	}

	if (!eaten)
	{
		self.nextthink = time + #CANNIBAL_EATRATE_MIN + (#CANNIBAL_EATRATE_MAX - #CANNIBAL_EATRATE_MIN) * random();
		return;
	}

	if (kind == "player")
		bprint(#PRINT_MEDIUM, p.netname, " eats ", victim, "'s still moving corpse!\n");
	else if (kind == "monster_corpse")
	{
		if (teammate)
			bprint(#PRINT_MEDIUM, p.netname, " eats his own team ", mname, " pet corpse\n");
		else
			bprint(#PRINT_MEDIUM, p.netname, " enjoys eating an enemy ", mname, " corpse\n");
	}
	else if (teammate)
		bprint(#PRINT_MEDIUM, p.netname, " eats an old companion corpse\n");
	else
		bprint(#PRINT_MEDIUM, p.netname, " eats an enemy corpse\n");

	// Level up every CANNIBAL_LEVELUP corpses
	p.cannibal_eaten = p.cannibal_eaten + 1;
	levelup = floor(p.cannibal_eaten / #CANNIBAL_LEVELUP);
	if (levelup * #CANNIBAL_LEVELUP == p.cannibal_eaten)
	if (p.cannibal_level < #CANNIBAL_LEVELS)
	{
		p.cannibal_level = p.cannibal_level + 1;
		st = ftos(p.cannibal_level + 1); // levels are shown starting at 1
		sprint(p, #PRINT_HIGH, "Your cannibal disgusting skills have been improved to level ", st, "!\n");
	}

	CannibalEnd();
};

// Lets the cannibal move again and removes the timer (self = timer)
void() CannibalEnd =
{
	local entity p;

	p = self.owner;

	if (p)
	if (HasJobAndActive(p, #JOB_CANNIBAL))
	{
		SetBitflagOnJob(p, #JOB_CANNIBAL, #JOB_ACTIVE, #FALSE);
		p.tfstate = p.tfstate - (p.tfstate & #TFSTATE_CANT_MOVE);
		if (p.health > 0)
			TeamFortress_SetSpeed(p);
	}

	dremove(self);
};
