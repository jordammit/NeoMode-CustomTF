/*
=======================================================================
INDICATOR.QC                                            ver. 2026-12-07
Author: ]STALLION[

FRIEND/ENEMY INDICATORS (Neo mode)

A triangle sprite floats over every player's head. Each viewer
sees it in their own colour:

  - No Neo: everyone is everyone's enemy, so all red.
  - Neo alive: Smiths see green over Smiths and red over Neo.
    Neo sees red over every Smith.
  - A disguised spy shows green to the team they're disguised as
    (and still green to their real team).

Hidden over: yourself, dead/gibbed players, feigning spies, hiding
thieves (either phase), anyone invisible, observers, and during the
end-of-game finale. Free-flying spectators see none; a spectator
tracking a player sees what that player sees. MVD demos/QTV show
none, because a demo has no single viewer to colour for.

The color rule is Teammate() / UndercoverTeammate() from
optimize.qc, which already route to Neo_teammate() in Neo mode, so
these always agree with who the game treats as friendly.

Needs the DP_SV_CUSTOMIZEENTITYFORCLIENT engine extension (PQWSV):
the server calls Indicator_Customize() for every client it is about
to send an indicator to, with self = indicator, other = viewer.
Clients need nothing special beyond progs/indicator.spr and
progs/indicator2.spr, which they download like any other model.

Sprites: frame 0 = enemy (red), frame 1 = friend (green).
indicator2.spr is an identical copy (see "Keeping up" below).

-------------------------------------------------------------------
Keeping up with the player model
-------------------------------------------------------------------

On the server the triangle and its player are always in the same
place. Clients draw them differently, though (checked in ezQuake's
cl_ents.c):

  - Other players are PREDICTED forward from their last known
    position by about 20 ms + how stale that player's last input
    is on the server + the time since the packet arrived.
  - The triangle is an ordinary entity, so it is SMOOTHED from its
    previous position to its latest one over one update, which
    puts it one update behind.

So the model runs ahead and the triangle trails. Two fixes, both
server-side:

  1. Snap. ezQuake restarts an entity's smoothing whenever its
     model index changes, and then draws it at its latest
     position. Alternating between two identical sprites on every
     packet to a viewer therefore gives the triangle alone the
     effect of cl_nolerp 1. Players don't have to turn off
     cl_nolerp for their whole view, which makes their own camera
     jerky.
  2. Push. Each packet places the triangle where the viewer's
     client will predict the player to be: along the player's
     velocity, by the same amount of time.

Settings: localinfo, re-read every second, so they can be
changed live:

  indicators         "off" disables the whole feature (map start)
  indicator_snap     1 (default) / 0: alternate sprites so
                     ezQuake doesn't smooth the triangle
  indicator_lead     push multiplier: 1 (default) = full
                     estimate, 0 = no push
  indicator_lead_ms  fixed part of the client's prediction, in
                     ms (default 20, from ezQuake's
                     "realtime - latency + 0.02")
  indicator_debug    1 = centerprint timing numbers for the
                     player you're aiming at (everyone sees
                     their own); 0 (default) = off

=======================================================================
*/

.entity indicator;		// on a player: their indicator entity
.entity indicator_of;	// on an indicator: the player it floats over
// on an indicator, .oldorigin = un-pushed position over the head

// On players (set from PlayerPostThink, which the engine runs once per
// packet it gets from that player, at the sv.time it also stores as
// that client's localtime)
.float ind_cmdtime;		// time their last packet was processed
.float ind_interval;	// smoothed seconds between their packets
.float ind_debug_next;	// next debug readout

// On players as viewers: flips once per packet sent to them
.float ind_flip;
.float ind_flip_time;

float indicator_enabled;
float indicator_mi1, indicator_mi2;	// model indexes of the two sprites

// localinfo settings
float indicator_settings_next;
float indicator_snap;
float indicator_lead_scale;
float indicator_lead_ms;
float indicator_debug;

// Parts of the last Indicator_LeadTime(), for the debug readout
float indicator_dbg_age;
float indicator_dbg_smooth;

#define INDICATOR_HEIGHT		46	// above origin; the top of a player's head is about +32
#define INDICATOR_CEILING_GAP	7	// sprite half-height + 1, to stay out of the ceiling
#define INDICATOR_FRAME_ENEMY	0	// red
#define INDICATOR_FRAME_FRIEND	1	// green
#define INDICATOR_DEFAULT_INTERVAL	0.013	// 77 packets/s until measured
#define INDICATOR_MAX_LEAD		0.3		// seconds

// NOTE: cpqccx loses a call's result if another call happens in the
// same expression (see BUG-cpqccx-return-slot.md). Every call below
// stands alone or is the only call in its expression; numbers go
// through a local before strcat() so ftos() can't clobber strcat's
// first argument. Locals must not share a name with any global (the
// mod has a global "s").

void() Indicator_Precache =
{
	indicator_enabled = #FALSE;

	if (!neo)	// set by UpdateInfos, which worldspawn runs before precaching
		return;
	if (infokey(world, "indicators") == "off")
		return;

	// checkextension is declared in vwep.qc. Only call it if the engine
	// says it has it (on old cpqwsv builds #99 is something else).
	if (!cvar("pr_checkextension"))
		return;
	if (!checkextension("DP_SV_CUSTOMIZEENTITYFORCLIENT"))
		return;

	precache_model("progs/indicator.spr");
	precache_model("progs/indicator2.spr");
	indicator_enabled = #TRUE;
	indicator_settings_next = 0;
};

void() Indicator_ReadSettings =
{
	local string val;

	val = infokey(world, "indicator_snap");
	if (val == "")
		indicator_snap = #TRUE;
	else if (stof(val))
		indicator_snap = #TRUE;
	else
		indicator_snap = #FALSE;

	val = infokey(world, "indicator_lead");
	if (val == "")
		indicator_lead_scale = 1;
	else
		indicator_lead_scale = stof(val);
	if (indicator_lead_scale < 0)
		indicator_lead_scale = 0;
	if (indicator_lead_scale > 3)
		indicator_lead_scale = 3;

	val = infokey(world, "indicator_lead_ms");
	if (val == "")
		indicator_lead_ms = 20;
	else
		indicator_lead_ms = stof(val);
	if (indicator_lead_ms < 0)
		indicator_lead_ms = 0;
	if (indicator_lead_ms > 200)
		indicator_lead_ms = 200;

	val = infokey(world, "indicator_debug");
	if (val == "")
		indicator_debug = #FALSE;
	else if (stof(val))
		indicator_debug = #TRUE;
	else
		indicator_debug = #FALSE;

	indicator_settings_next = time + 1;
};

// Should p have a visible indicator at all, for anyone?
float(entity p) JK_HasBody;

float(entity p) Indicator_OwnerShown =
{
	local float standin;

	if (!p.is_connected)
		return #FALSE;
	if (p.flags & #FL_FINALIZED)
		return #FALSE;
	if (p.health <= 0 || p.deadflag != #DEAD_NO)
		return #FALSE;
	if (p.playerclass == #PC_UNDEFINED || !p.team_no)
		return #FALSE;

	// Spies feigning death
	if (p.is_feigning)
		return #FALSE;

	// Thieves hiding, either phase. Hiding swaps to eyes.mdl then the
	// null model, which the model check below would also catch; the
	// flags make it explicit.
	if (HasJobAndBits(p, #JOB_THIEF, #JOB_ACTIVE | #JOB_FULL_HIDE))
		return #FALSE;

	// Invisible (ring, spy invisibility, thief) or not drawn at all.
	// Don't compare against modelindex_player: it's one global that
	// tfort.qc zeroes when anyone enters the no-model state, and Neo
	// may get his own models (PLAN-neo-smith-models.md).
	standin = JK_HasBody(p);
	if (standin)
		return #TRUE; // Jump Kit run, the stand-in is drawn
	if (!p.modelindex || p.modelindex == modelindex_eyes || p.modelindex == modelindex_null)
		return #FALSE;

	return #TRUE;
};

// How far ahead (in seconds of p's movement) viewer's client draws p's
// model compared with where it would draw the triangle without a push.
// Unscaled; the caller applies indicator_lead_scale.
float(entity p, entity viewer) Indicator_LeadTime =
{
	local float age, smooth, vi, pi;

	// Exactly the "msec" the engine sends viewer for p in this packet:
	// sv.time - p's cl->localtime (capped at 255 ms, like the engine).
	age = time - p.ind_cmdtime;
	if (age < 0)
		age = 0;
	if (age > 0.255)
		age = 0.255;

	vi = viewer.ind_interval;
	if (!vi)
		vi = #INDICATOR_DEFAULT_INTERVAL;
	pi = p.ind_interval;
	if (!pi)
		pi = #INDICATOR_DEFAULT_INTERVAL;

	if (indicator_snap)
	{
		// Triangle drawn at its latest position; the model keeps
		// moving until the next packet, half a packet on average.
		smooth = vi * 0.5;
	}
	else
	{
		// Smoothed: the triangle trails by one change of position,
		// which happens at the slower of the two packet rates.
		smooth = vi;
		if (pi > smooth)
			smooth = pi;
	}

	indicator_dbg_age = age;
	indicator_dbg_smooth = smooth;

	return indicator_lead_ms * 0.001 + age + smooth;
};

// Engine callback: self = indicator, other = the viewer. Runs once per
// client per packet for each indicator, so keep it cheap. Don't call
// remove(), spawn() or setorigin() in here; the server is in the
// middle of building packets. (Plain .origin/.modelindex/.frame writes
// are fine: the engine copies them right after this returns.)
// Indicator_Customize's push, for other things drawn on a player
float(entity p, entity viewer) Indicator_Lead =
{
	local float lead;

	if (!indicator_enabled || !indicator_lead_scale)
		return 0;
	lead = Indicator_LeadTime(p, viewer);
	lead = lead * indicator_lead_scale;
	if (lead > #INDICATOR_MAX_LEAD)
		lead = #INDICATOR_MAX_LEAD;
	return lead;
};

float() Indicator_Customize =
{
	local entity p;
	local float friendly, lead;

	if (!neo)
		return #FALSE;

	// MVD demos and QTV: no single viewer, so show nothing
	if (other == world)
		return #FALSE;

	p = self.indicator_of;

	// Nothing over your own head
	if (other == p)
		return #FALSE;

	// Free-flying spectators and observers with no team
	if (other.classname != "player" || !other.team_no)
		return #FALSE;

	if (p.indicator != self)	// orphan; Indicator_Think removes it
		return #FALSE;
	if (!Indicator_OwnerShown(p))
		return #FALSE;

	// Teammate() covers the real team (and the no-Neo free-for-all).
	// UndercoverTeammate() is true when p is a spy disguised as other's
	// team; only ask it for players who are actually disguised.
	//
	// Keep the two calls in separate statements. This compiler leaves a
	// call's result in the shared return slot, so in
	// "Teammate(..) || UndercoverTeammate(..)" the second call overwrites
	// the first before the OR runs, and every Smith came out red.
	friendly = Teammate(p, other);
	if (!friendly && p.undercover_team)
		friendly = UndercoverTeammate(p, other);

	if (friendly)
		self.frame = #INDICATOR_FRAME_FRIEND;
	else
		self.frame = #INDICATOR_FRAME_ENEMY;

	// Snap: a different sprite on each packet to this viewer. The flip
	// happens once per server frame per viewer (one packet each), no
	// matter how many indicators they can see, so they all agree.
	if (indicator_snap)
	{
		if (other.ind_flip_time != time)
		{
			other.ind_flip_time = time;
			other.ind_flip = !other.ind_flip;
		}
		if (other.ind_flip)
			self.modelindex = indicator_mi2;
		else
			self.modelindex = indicator_mi1;
	}
	else
		self.modelindex = indicator_mi1;

	// Push: where this viewer's client will draw p's model
	self.origin = self.oldorigin;
	if (indicator_lead_scale && p.velocity != '0 0 0')
	{
		lead = Indicator_LeadTime(p, other);
		lead = lead * indicator_lead_scale;
		if (lead > #INDICATOR_MAX_LEAD)
			lead = #INDICATOR_MAX_LEAD;
		self.origin = self.oldorigin + p.velocity * lead;
	}

	return #TRUE;
};

// Removes indicators whose player left or got a new one
void() Indicator_Think =
{
	if (self.indicator_of.indicator != self)
	{
		dremove(self);
		return;
	}

	self.nextthink = time + 1;
};

// self = the viewer. Centerprints the numbers behind the push for the
// player they're aiming at.
void() Indicator_Debug =
{
	local entity p, best;
	local vector eye, dir;
	local float d, bestd, spd, lt, gap, push, rate;
	local string msg, num, mode;

	self.ind_debug_next = time + 0.25;

	makevectors(self.v_angle);
	eye = self.origin + self.view_ofs;

	best = world;
	bestd = 0.9;	// within ~25 degrees of the crosshair
	p = find(world, classname, "player");
	while (p)
	{
		if (p != self && p.indicator != world)
		{
			dir = normalize(p.origin - eye);
			d = dir * v_forward;
			if (d > bestd)
			{
				traceline(eye, p.origin, #TRUE, self);
				if (trace_fraction == 1)
				{
					best = p;
					bestd = d;
				}
			}
		}
		p = find(p, classname, "player");
	}

	if (best == world)
	{
		centerprint(self, "indicator debug\naim at a player\n");
		return;
	}

	spd = vlen(best.velocity);
	lt = Indicator_LeadTime(best, self);
	gap = spd * lt;
	push = gap * indicator_lead_scale;
	if (lt * indicator_lead_scale > #INDICATOR_MAX_LEAD)
		push = spd * #INDICATOR_MAX_LEAD;

	if (indicator_snap)
		mode = "snap";
	else
		mode = "smoothed";

	msg = "indicator debug: ";
	msg = strcat(msg, best.netname);

	num = ftos(floor(spd + 0.5));
	msg = strcat(msg, "\n\nspeed ");
	msg = strcat(msg, num);

	num = ftos(floor(indicator_dbg_age * 1000 + 0.5));
	msg = strcat(msg, " ups\ntheir input age ");
	msg = strcat(msg, num);

	rate = best.ind_interval;
	if (rate)
		rate = floor(1 / rate + 0.5);
	num = ftos(rate);
	msg = strcat(msg, " ms\ntheir packets/s ");
	msg = strcat(msg, num);

	rate = self.ind_interval;
	if (rate)
		rate = floor(1 / rate + 0.5);
	num = ftos(rate);
	msg = strcat(msg, "\nyour packets/s ");
	msg = strcat(msg, num);

	msg = strcat(msg, "\ntriangle: ");
	msg = strcat(msg, mode);
	num = ftos(floor(indicator_dbg_smooth * 1000 + 0.5));
	msg = strcat(msg, " (");
	msg = strcat(msg, num);

	num = ftos(floor(gap + 0.5));
	msg = strcat(msg, " ms)\n\nmodel ahead by ~");
	msg = strcat(msg, num);

	num = ftos(floor(lt * 1000 + 0.5));
	msg = strcat(msg, " units\n(");
	msg = strcat(msg, num);

	num = ftos(floor(push + 0.5));
	msg = strcat(msg, " ms of movement)\npush applied ");
	msg = strcat(msg, num);

	num = ftos(indicator_lead_scale);
	msg = strcat(msg, " units (x");
	msg = strcat(msg, num);
	msg = strcat(msg, ")\n");

	centerprint(self, msg);
};

// Called from PlayerPostThink (self = player) so the indicator moves
// every time the player does.
void() Indicator_Update =
{
	local entity ind;
	local vector top;
	local float dt;

	if (!indicator_enabled)
		return;

	if (time >= indicator_settings_next)
		Indicator_ReadSettings();

	// Packet timing. PostThink runs once per packet from this player,
	// at the same sv.time the engine stores as their localtime.
	dt = time - self.ind_cmdtime;
	if (self.ind_cmdtime && dt > 0 && dt < 0.25)
	{
		if (self.ind_interval)
			self.ind_interval = self.ind_interval * 0.9 + dt * 0.1;
		else
			self.ind_interval = dt;
	}
	self.ind_cmdtime = time;

	ind = self.indicator;
	if (ind == world || ind.indicator_of != self || ind.classname != "indicator")
	{
		ind = spawn();
		ind.classname = "indicator";
		ind.indicator_of = self;
		ind.solid = #SOLID_NOT;
		ind.movetype = #MOVETYPE_NONE;
		ind.takedamage = #DAMAGE_NO;
		setmodel(ind, "progs/indicator2.spr");
		indicator_mi2 = ind.modelindex;
		setmodel(ind, "progs/indicator.spr");
		indicator_mi1 = ind.modelindex;
		setsize(ind, '0 0 0', '0 0 0');
		ind.customizeentityforclient = Indicator_Customize;
		ind.think = Indicator_Think;
		ind.nextthink = time + 1;
		self.indicator = ind;
	}

	// A sprite inside a ceiling is in no one's PVS, so under low ceilings
	// pull it down to just below the ceiling instead.
	top = self.origin + '0 0 1' * #INDICATOR_HEIGHT;
	traceline(self.origin, top, #TRUE, self);
	if (trace_fraction < 1)
		top = trace_endpos - '0 0 1' * #INDICATOR_CEILING_GAP;

	setorigin(ind, top);
	ind.oldorigin = top;	// Indicator_Customize pushes from here

	if (indicator_debug && time >= self.ind_debug_next)
		Indicator_Debug();
};

// Called from ClientDisconnect
void(entity p) Indicator_Remove =
{
	if (p.indicator != world && p.indicator.indicator_of == p && p.indicator.classname == "indicator")
		dremove(p.indicator);
	p.indicator = world;
};
