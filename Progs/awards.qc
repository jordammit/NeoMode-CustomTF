// STAL: Neo Mode end-of-game awards (GoldenEye: Source style), the human's list of 2026-12-15
// Shown by PrintResults (cpstuff.qc) in place of the results when Neo Mode is on

#define AW_DEJAVU_DIST   192  // same spot, for Deja Vu
#define AW_MIN_MINUTES   3    // Mostly Harmless and Shortest Uplink need this long in the game
#define AW_MIN_KILLS     5    // Most Professional

.float aw_spawntime;      // start of this life
.float aw_neostart;       // start of this Neo reign
.float aw_neotime;        // seconds as Neo, finished reigns
.float aw_bestreign;      // longest finished reign
.float aw_reignkills;     // kills in this reign
.float aw_bestreignkills; // most kills in a finished reign
.float aw_neodmg;         // damage dealt to Neo
.float aw_good;           // good chance outcomes
.float aw_bad;            // bad chance outcomes
.float aw_legs;           // leg damage dealt
.float aw_kills;          // enemy players killed
.float aw_deaths;
.float aw_bestlife;       // longest finished life
.float aw_tkdmg;          // damage dealt to teammates
.float aw_lemming;        // suicides and deaths to the world
.float aw_dejavu;         // repeat deaths
.entity aw_lastkiller;    // last death, for Deja Vu
.float aw_lastdmsg;
.vector aw_lastpos;

void() Award_Reset =
{
	self.aw_spawntime = time;
	self.aw_neostart = 0;
	self.aw_neotime = 0;
	self.aw_bestreign = 0;
	self.aw_reignkills = 0;
	self.aw_bestreignkills = 0;
	self.aw_neodmg = 0;
	self.aw_good = 0;
	self.aw_bad = 0;
	self.aw_legs = 0;
	self.aw_kills = 0;
	self.aw_deaths = 0;
	self.aw_bestlife = 0;
	self.aw_tkdmg = 0;
	self.aw_lemming = 0;
	self.aw_dejavu = 0;
	self.aw_lastkiller = world;
	self.aw_lastdmsg = 0;
	self.aw_lastpos = '0 0 0';
};

void() Award_Spawn =
{
	self.aw_spawntime = time;
};

// The player behind a hit: the player, or the owner of a summon, building or projectile
entity(entity e) Award_Credit =
{
	if (e.classname == "player")
		return e;
	if (e.real_owner.classname == "player")
		return e.real_owner;
	if (e.owner.classname == "player")
		return e.owner;
	return world;
};

void(entity p) Award_NeoStart =
{
	p.aw_neostart = time;
	p.aw_reignkills = 0;
};

void(entity p) Award_NeoEnd =
{
	local float reign;

	if (p.aw_neostart <= 0)
		return;
	reign = time - p.aw_neostart;
	p.aw_neotime = p.aw_neotime + reign;
	if (reign > p.aw_bestreign)
		p.aw_bestreign = reign;
	if (p.aw_reignkills > p.aw_bestreignkills)
		p.aw_bestreignkills = p.aw_reignkills;
	p.aw_neostart = 0;
	p.aw_reignkills = 0;
};

void(entity p, float bad) Award_Chance =
{
	if (p.classname != "player")
		return;
	if (bad)
		p.aw_bad = p.aw_bad + 1;
	else
		p.aw_good = p.aw_good + 1;
};

// Called from HurtLegs, where self is the shooter or their projectile
void(entity victim, float legs) Award_Legs =
{
	local entity atk;

	if (legs <= 0)
		return;
	atk = Award_Credit(self);
	if (atk == world || atk == victim)
		return;
	if (Teammate(atk, victim))
		return;
	atk.aw_legs = atk.aw_legs + legs;
};

void(entity targ, entity attacker, float awdmg) Award_Damage =
{
	local entity atk;

	if (awdmg <= 0 || targ.classname != "player")
		return;
	atk = Award_Credit(attacker);
	if (atk == world || atk == targ)
		return;
	if (neo && targ == neoLives)
		atk.aw_neodmg = atk.aw_neodmg + awdmg;
	else if (Teammate(atk, targ))
		atk.aw_tkdmg = atk.aw_tkdmg + awdmg;
};

// Called from ClientObituary, before Neo changes hands
void(entity targ, entity attacker) Award_Death =
{
	local entity atk;
	local float life, dist;

	if (targ.classname != "player")
		return;

	targ.aw_deaths = targ.aw_deaths + 1;
	life = time - targ.aw_spawntime;
	if (life > targ.aw_bestlife)
		targ.aw_bestlife = life;

	atk = Award_Credit(attacker);
	if (atk == world || atk == targ)
	{
		if (atk == targ || attacker == world) // not map turrets and traps
			targ.aw_lemming = targ.aw_lemming + 1;
		targ.aw_lastkiller = world;
		return;
	}

	if (!Teammate(atk, targ))
	{
		atk.aw_kills = atk.aw_kills + 1;
		if (neo && atk == neoLives)
			atk.aw_reignkills = atk.aw_reignkills + 1;
	}

	// Deja Vu: same killer, same way, same spot as last time
	dist = vlen(targ.origin - targ.aw_lastpos);
	if (targ.aw_lastkiller == atk && targ.aw_lastdmsg == deathmsg && dist < #AW_DEJAVU_DIST)
		targ.aw_dejavu = targ.aw_dejavu + 1;
	targ.aw_lastkiller = atk;
	targ.aw_lastdmsg = deathmsg;
	targ.aw_lastpos = targ.origin;
};

// Seconds as "m:ss"
string(float secs) Award_Time =
{
	local float m, sec;
	local string st, st2;

	secs = floor(secs);
	m = floor(secs / 60);
	sec = secs - m * 60;
	st = ftos(m);
	st2 = ftos(sec);
	if (sec < 10)
		st = strcat(st, ":0");
	else
		st = strcat(st, ":");
	st = strcat(st, st2);
	return st;
};

// STAL: v with one decimal and no leading spaces
string(float v) Award_Tenths =
{
	local float whole, tenth;
	local string st, st2;

	whole = floor(v);
	tenth = rint((v - whole) * 10);
	st = ftos(whole);
	if (tenth == 0)
		return st;
	st2 = ftos(tenth);
	st = strcat(st, ".");
	st = strcat(st, st2);
	return st;
};

// Prints one award line; what is how the winner earned it
void(string title, entity winner, string what) Award_Line =
{
	local string st, padding;
	local float padn;

	if (winner == world)
		return;
	padn = 20 - strlen(title); // STAL: titles right-aligned, the longest is 20
	if (padn > 0)
	{
		padding = padstr("", padn);
		bprint(#PRINT_HIGH, padding);
	}
	st = colstr(title, #COLSTR_RED);
	bprint(#PRINT_HIGH, st, ": ");
	bprint(#PRINT_HIGH, winner.netname, " (", what);
	bprint(#PRINT_HIGH, ")\n");
};

// One award: which = the award, returns its score for p (below 0 = not eligible)
float(entity p, float which) Award_Score =
{
	local float v, awmins, cur;

	awmins = (time - p.connect_time) / 60;
	cur = 0;
	if (neo && p == neoLives && p.aw_neostart > 0)
		cur = time - p.aw_neostart;

	if (which == 0) // The One
		v = p.aw_neotime + cur;
	else if (which == 1) // Blind Messiah
	{
		v = p.aw_bestreign;
		if (cur > v)
			v = cur;
	}
	else if (which == 2) // Walking the Path
	{
		v = p.aw_bestreignkills;
		if (cur > 0)
		if (p.aw_reignkills > v)
			v = p.aw_reignkills;
	}
	else if (which == 3) // Agent of the Month
		v = p.aw_neodmg;
	else if (which == 4) // Lucky Charm
		v = p.aw_good;
	else if (which == 5) // Kneecapper
		v = p.aw_legs;
	else if (which == 6) // Most Professional
	{
		if (p.aw_kills < #AW_MIN_KILLS)
			return -1;
		v = p.aw_deaths;
		if (v < 1)
			v = 1;
		v = p.aw_kills / v;
	}
	else if (which == 7) // Longest Uplink
	{
		v = p.aw_bestlife;
		if (p.health > 0)
		if (time - p.aw_spawntime > v)
			v = time - p.aw_spawntime;
	}
	else if (which == 8) // Shortest Uplink
	{
		if (awmins < #AW_MIN_MINUTES || p.aw_deaths < 1)
			return -1;
		v = p.aw_deaths / awmins;
	}
	else if (which == 9) // Glitch in the Matrix
		v = p.aw_tkdmg;
	else if (which == 10) // W32.Jinxed/F
		v = p.aw_bad;
	else if (which == 11) // Lemming
		v = p.aw_lemming;
	else if (which == 12) // Mostly Harmless: least damage a minute, scored negative
	{
		if (awmins < #AW_MIN_MINUTES)
			return -1;
		v = 100000 - p.#dmg_dealt / awmins;
	}
	else // Deja Vu
		v = p.aw_dejavu;

	if (v <= 0)
		return -1;
	return v;
};

// Text for the winner's score
string(entity p, float which, float v) Award_What =
{
	local string st, st2;
	local float awmins;

	if (which <= 1 || which == 7)
		return Award_Time(v);
	if (which == 6 || which == 8 || which == 12)
	{
		awmins = (time - p.connect_time) / 60;
		if (which == 12)
			v = p.#dmg_dealt / awmins;
		v = floor(v * 10) / 10;
		st = Award_Tenths(v); // STAL: ftos pads fractions to 5 characters
		if (which == 6)
			st2 = " kills a death";
		else if (which == 8)
			st2 = " deaths a minute";
		else
			st2 = " damage a minute";
		st = strcat(st, st2);
		return st;
	}
	v = floor(v);
	st = ftos(v);
	if (which == 2)
		st2 = " kills";
	else if (which == 3 || which == 9)
		st2 = " damage";
	else if (which == 4 || which == 10)
		st2 = " rolls";
	else if (which == 5)
		st2 = " leg damage";
	else if (which == 11)
		st2 = " times";
	else if (which == 13)
		st2 = " repeats";
	else
		st2 = "";
	st = strcat(st, st2);
	return st;
};

string(float which) Award_Title =
{
	if (which == 0)  return "The One";
	if (which == 1)  return "Blind Messiah";
	if (which == 2)  return "Walking the Path";
	if (which == 3)  return "Agent of the Month";
	if (which == 4)  return "Lucky Charm";
	if (which == 5)  return "Kneecapper";
	if (which == 6)  return "Most Professional";
	if (which == 7)  return "Longest Uplink";
	if (which == 8)  return "Shortest Uplink";
	if (which == 9)  return "Glitch in the Matrix";
	if (which == 10) return "W32.Jinxed/F";
	if (which == 11) return "Lemming";
	if (which == 12) return "Mostly Harmless";
	return "Deja Vu";
};

void() Award_Print =
{
	local entity p, best;
	local float which, v, bestv, shown;
	local string title, what;

	shown = 0;
	which = 0;
	while (which < 14)
	{
		best = world;
		bestv = 0;
		p = find(world, classname, "player");
		while (p)
		{
			if (p.is_connected && p.playerclass != #PC_UNDEFINED)
			{
				v = Award_Score(p, which);
				if (v > bestv) // ties: the first player found
				{
					bestv = v;
					best = p;
				}
			}
			p = find(p, classname, "player");
		}
		if (best != world)
		{
			title = Award_Title(which);
			what = Award_What(best, which, bestv);
			Award_Line(title, best, what);
			shown = shown + 1;
		}
		which = which + 1;
	}
	if (!shown)
		bprint(#PRINT_HIGH, "None this game\n");
};
