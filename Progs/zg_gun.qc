/*=======================================================//
// zg_gun.QC - CustomTF 3.2.OfN           - 20/01/2024 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains all the zero-grav-gun by "The Gizmo"
---------------------------------------------------------//
 This code is originally from The Gizmo, XavioR modded it
 then agent readded it to mega, and then I did copy and 
 paste most of it to Prozac CustomTF...
=========================================================*/
/*
	gweapons.qc - Gizmo's new Coop weapons

	FIXME: rename file?
*/
#define GW_ALLOW_PICKUP_ITEM
float (entity test) ZG_ItemType;
#ifdef GW_ALLOW_PICKUP_ITEM
void(entity pickupee) ZG_FireItem;
float (entity test) ZG_ItemType;
void () ZG_ammobox_regen;
//#endif

//==============================================================

//Returns true if the entity is a building -- UPDATE THIS WHEN A NEW ONE IS ADDED
// Xav: move this to seperate CPSTUFF file?
/*COMMENTED OUT BY OFTEN 2024 - Already have the function
float(entity tester_e) IsBuilding =
{
	if (
//		tester_e.classname == "building_sentrygun" ||
//		tester_e.classname == "building_sentrygun_base" ||
//		tester_e.classname == "building_tesla" ||
//		tester_e.classname == "building_dispenser" ||
		tester_e.classname == "building_camera" ||
		tester_e.classname == "building_arawana" ||
		tester_e.classname == "building_teleporter"||
   		tester_e.classname == "building_fieldgen"||
		tester_e.classname == "building_sensor"
	   )
		return #TRUE;
	return #FALSE;
};*/

/*
=============================
Zero-Gravity gun
=============================
*/

#define ZG_PICKUPDIST_EXTRA			48				// extra distance added to pickupee's maxs, was 32


// FIXME: change some of these to macros
.entity pickedupobject_hands;
.entity pickupthink_hands;
.entity _oldowner;
.float oldmovetype;

.vector orig_origin; // January 2024 OfN

// STAL: Neo Mode, Neo's zero gravity gun grabs enemy players
.entity zg_carrier;    // on a held player: who holds him
.float zg_holdend;     // he drops then
.float zg_nograb;      // no grabbing him again before this
.entity zg_thrower;    // who threw him
.float zg_thrown;      // when; a fall that kills before landing is the thrower's frag
#define ZG_HOLD_TIME     3
#define ZG_REGRAB_TIME   3
#define ZG_THROW_SPEED   600  // T_DaedalusTouch's jump, 400, times 1.5 for Gymnast
#define ZG_HEAVY_SPEED   0.3  // carrying a sentry gun or tesla: 70% slower


void (entity pickuper, float toss) zg_drop;
float (entity pickupee) zg_getpickupdist;


float (entity ent) InSolid;	// XavioR: moved to mtf_coop.qc


// Borrowed from PRZ-COOP (by The Gizmo)
//====================================

/*
	InSolid - checks if the entity is inside the world or another entity

	FIXME: use this for validating spawn points too?
*/

// STAL backport: CuTF 09 has its own InSolid (optimize.qc)
/*
float (entity ent) InSolid =
{
	local entity tente, oself;
	local vector oldownerorg, oldorg, neworg;
	local float ret;

	// 2/28/08: since we can't use ent.owner as the owner for tente.owner, link ent.owner out of the way
	if ( ent.owner != world ) {
		oldownerorg = ent.owner.origin;
		ent.owner.origin_z = ent.owner.origin_z + ent.owner.maxs_z * 2;
		setorigin( ent.owner, ent.owner.origin + '0 0 200' );
	}

	tente = spawn ();
	tente.owner = ent;
	tente.solid = #SOLID_SLIDEBOX;
	tente.movetype = #MOVETYPE_STEP;
	//tente.flags = FL_FLY;
	tente.flags = #FL_ONGROUND | #FL_PARTIALGROUND;
	setsize (tente, ent.mins, ent.maxs);
	setorigin (tente, ent.origin);

// check if we're inside something
	oself = self;
	self = tente;

	oldorg = tente.origin;
	ret = walkmove (0, 0);
	neworg = tente.origin;
	setorigin (tente, oldorg);

	if (oldorg != neworg && !droptofloor())
		ret = #FALSE;

	self = oself;

	// set origin back to normal if needed
	if ( ent.owner != world )
		setorigin( ent.owner, oldownerorg );

	remove (tente);
	return !ret;
//	return qc_droptofloor (ent, 4096, #TRUE);
};
*/



//=======================


void (entity pickuper, entity pickupee, vector destt) zg_movetowards =
{
	local float vel, distfrompickuper;

	if (pickupee == world) {
		bprint(2, "zg_movetowards: pickupee is world, so wtf?\n");
		return;
	}
	
	vel = vlen (pickupee.origin - destt);
	distfrompickuper = vlen(pickuper.origin - pickupee.origin);

	if (distfrompickuper > zg_getpickupdist(pickupee) + 32) {
		pickupee.velocity = '0 0 0';
		zg_drop (pickuper, /*FALSE*/2);
		return;
	}

	if (pickupee.origin != destt)
		pickupee.velocity = pickuper.velocity + ((normalize(destt - pickupee.origin) * vel) * 10);
	else
		pickupee.velocity = pickuper.velocity;
};


float (entity pickupee) zg_getpickupdist =
{
	local float sizex, sizey;

	if (pickupee.solid == #SOLID_NOT || pickupee.solid == #SOLID_TRIGGER || (!pickupee.mins_x && !pickupee.maxs_x))
		return #ZG_PICKUPDIST_EXTRA;

	sizex = pickupee.maxs_x + #ZG_PICKUPDIST_EXTRA/*(pickupee.mins_x * -1) + pickupee.maxs_x*/;
	sizey = pickupee.maxs_y + #ZG_PICKUPDIST_EXTRA/*(pickupee.mins_y * -1) + pickupee.maxs_y*/;

	// go for the biggest side
	if (sizex >= sizey)
		return sizex;
	else
		return sizey;
};


float (entity source, entity targ) zg_infront =
{
	local vector	vec;
	local float		dot;
	
	makevectors (source.angles);

	vec = normalize (targ.origin - source.origin);
	dot = vec * v_forward;
	
	if ( dot > 0.3)
	{
		return #TRUE;
	}
	return #FALSE;
};


// STAL: Neo grabs a living enemy player nobody holds and he didn't just let go
float (entity grabber, entity test) ZG_CanGrabPlayer =
{
	if (!neo || grabber != neoLives || test == grabber)
		return #FALSE;
	if (test.classname != "player" || test.health <= 0 || test.deadflag != #DEAD_NO)
		return #FALSE;
	if (test.playerclass == #PC_UNDEFINED || test.zg_carrier != world || test.zg_nograb > time)
		return #FALSE;
	if (Teammate(grabber, test))
		return #FALSE;
	return #TRUE;
};

float (entity tester_e, entity test) zg_invalidtarget =
{
	local float grab;

//	if (test.classname == "detpack")
//		return FALSE;
	//if (test.classname == "merchant")
	//	return #TRUE;
	if (test.classname == "rune") // January 2024
		return #TRUE; 
	if (test.classname == "timer")
		return #TRUE;
	if (test.classname == "building_tesla" && test.tf_items & #NIT_TESLA_CLOAKING) // January 2024
		return #TRUE;
	//else if (test.is_minion == 1)
	//	return TRUE;
#ifdef GW_ALLOW_PICKUP_ITEM
	if (test.flags & #FL_ITEM) {
		if (ZG_ItemType(test) > 0)
			return #FALSE;

		return 3;
	}
#endif
	if (test.solid == #SOLID_BSP || test == world || test.movetype == #MOVETYPE_NONE || test.pickedupobject_hands == test)
		return #TRUE;
	if (test.flags & #FL_MONSTER || !zg_infront(tester_e, test))
		return #TRUE;
	if (IsBuilding(test) && test.real_owner != tester_e)
		return 2;
#ifndef GW_ALLOW_PICKUP_ITEM
	if (test.flags & #FL_ITEM)
		return 3;
#endif
	if (test.flags & #FL_CLIENT)
	{
		grab = ZG_CanGrabPlayer(tester_e, test); // STAL: Neo Mode
		if (grab)
			return #FALSE;
		return #TRUE;
	}
	if (test.health > 0 && IsMonster(test))//test.is_monster == 1)
		return #TRUE;
		
		
	return #FALSE;
};

entity (entity source) zg_findtarget =
{
	local entity radiusent;
	local float ret, badpickup;

	makevectors (source.v_angle);

	// try directly at what we're looking at
	traceline (source.origin, (source.origin + '0 0 16') + v_forward*64, #TL_ANY_SOLID, source);

	if (trace_fraction != 1.0 && !(ret = zg_invalidtarget(source, trace_ent)))
		return trace_ent;

	if (ret > 1)
		badpickup = ret;

	// if nothing's directly infront try scanning for something
	radiusent = findradius (source.origin, 64);

	while (radiusent) {
		if (!(ret = zg_invalidtarget(source, radiusent)))
			return radiusent;

		if (ret > 1)
			badpickup = ret;

		radiusent = radiusent.chain;
	}

	if (source.flags & #FL_CLIENT) {
		if (badpickup == 2)
			sprint (source, #PRINT_HIGH, "Sorry, only the owner can pickup his builds!\n");
#ifdef GW_ALLOW_PICKUP_ITEM
		else if (badpickup == 3)
			sprint (source, #PRINT_HIGH, "You cannot pick up this item\n");
#else
		else if (badpickup == 3)
			sprint (source, #PRINT_HIGH, "Sorry, picking up items is disabled!\n");
#endif
		else
			sprint (source, #PRINT_HIGH, "There's nothing there to pickup\n");
	}

	return world;
};


//=======================


void () zg_think =
{
	local entity pickuper, pickupee;
	local float zgreach, zgdist;

	pickuper = self.owner;
	pickupee = self.owner.pickedupobject_hands;

	// if the pickuper doesn't have anything picked up then remove ourself
	if (pickupee == world)
		remove (self);

	// check if the pickuper is dead, FIXME: change if pickuper left
	if (pickuper.health <= 0 || (pickupee.takedamage && pickupee.health <= 0) || pickupee.model == "" || !pickuper.is_connected)	// *
		zg_drop (pickuper, #FALSE);

	// OfN - January 2024 - Drop the stuff if no grav gun weapon (judoed for example)
	if (!(pickuper.cutf2_items & #CUTF2_ZG_GUN)) // STAL: a cutf2 item now
		zg_drop (pickuper, #FALSE);
	// End OfN

	// STAL: a held player drops when the hold runs out; ZG_CarriedPreThink moves him
	if (pickupee.classname == "player")
	{
		if (time >= pickupee.zg_holdend || !pickupee.is_connected)
		{
			zg_drop (pickuper, 2);
			return;
		}
		zgreach = zg_getpickupdist(pickupee);
		zgdist = vlen(pickuper.origin - pickupee.origin);
		if (zgdist > zgreach + 32)
		{
			zg_drop (pickuper, 2);
			return;
		}
	}

	makevectors (pickuper.v_angle);

	// OfN - January 2024 - Make picked up stuff to rotate to their angle-state when it got picked up
	if (pickupee.classname == "building_sentrygun" || pickupee.classname == "building_miniturret")
	{
		//local float Rot_Width;
		//Rot_Width = #SENTRY_ROTATIONWIDTH*2;
		pickupee.waitmin = (pickupee.dest2_y + pickuper.angles_y);// - #SENTRY_ROTATIONWIDTH;
		//pickupee.waitmin = (pickuper.angles_y + pickupee.dest2_y) - #SENTRY_ROTATIONWIDTH;//(Rot_Width/2);
		pickupee.waitmin = anglemod(pickupee.waitmin);
		pickupee.waitmax = pickupee.waitmin + #SENTRY_ROTATIONWIDTH * 2;//Rot_Width;
	}
	else
		pickupee.angles_y = pickupee.dest2_y + pickuper.angles_y;
		//pickupee.angles_y = pickuper.angles_y + pickupee.dest2_y;// - pickupee.dest2_y);// - pickupee.dest1_y;// - pickupee.dest1_y);
		//pickupee.angles_y = pickupee.dest1_y - pickuper.angles_y;
	// End OfN January 2024

	// this is based upon the entity's size
/*
	// there's a bug in cpqwsv, for some reason the trace_endpos is screwed on this, works fine on other qwsv's
	traceline (pickuper.origin, (pickuper.origin + '0 0 16') + v_forward*zg_getpickupdist(pickupee), #TL_BSP_ONLY, pickuper);
*/
#ifdef GW_ALLOW_PICKUP_ITEM
	if (ZG_ItemType(pickupee) > 0)
		trace_endpos = (pickuper.origin + '0 0 16') + v_forward*zg_getpickupdist(pickupee)*1.25;
	else
#endif
	trace_endpos = (pickuper.origin + '0 0 16') + v_forward*zg_getpickupdist(pickupee);

	if (pickupee.classname != "player") // STAL
	zg_movetowards (pickuper, pickupee, trace_endpos);

	self.nextthink = time + 0.05;

	if (pickuper.weaponmodel == "progs/v_blight.mdl")
	{
		local float timebits;
		timebits = floor(time*10);///2);

		if ((timebits & 1) == 0 && !(timebits & 2))
			pickuper.weaponframe = 0;
		else if ((timebits & 1) == 1 && !(timebits & 2))
			pickuper.weaponframe = 1;
		else if ((timebits & 2) == 2 && !(timebits & 1))
			pickuper.weaponframe = 2;
		else if ((timebits & 3) == 3)
			pickuper.weaponframe = 1;

		local float lastsound;

		lastsound = pickupee.dest2_x;

		if (time > lastsound)
		{
			sound(pickuper,#CHAN_WEAPON,"misc/ffhum.wav",1,#ATTN_NORM);
			lastsound = time + 1.0;

			pickupee.dest2_x = lastsound;
		}
	}
};


// STAL: lets go of a held player. Fire throws him (toss 0), a hold that runs
// out or a carrier who can't throw just drops him (2, or no gun)
void (entity pickuper, entity pickupee, float toss) ZG_ReleasePlayer =
{
	pickupee.zg_carrier = world;
	pickupee.zg_nograb = time + #ZG_REGRAB_TIME;
	if (pickupee.movetype != #MOVETYPE_FLY)
		pickupee.oldmovetype = pickupee.movetype; // died while held: keep the death's
	TeamFortress_SetSpeed(pickupee);

	if (toss == 2 || pickuper.health <= 0 || pickupee.health <= 0)
		return;
	if (!(pickuper.cutf2_items & #CUTF2_ZG_GUN))
		return;
	pickupee.velocity_z = pickupee.velocity_z / 3;
	pickupee.velocity = pickupee.velocity + v_forward * #ZG_THROW_SPEED;
	if (pickupee.velocity_z < 200)
		pickupee.velocity_z = 200;
	pickupee.zg_thrower = pickuper;
	pickupee.zg_thrown = time;
};

void (entity pickuper, float toss) zg_drop =
{
	local entity pickupee, oldself;

	pickupee = pickuper.pickedupobject_hands;

	makevectors (pickuper.v_angle);

	// checked based upon the entity's size
	//traceline (pickuper.origin, (pickuper.origin + '0 0 16') + v_forward*64, #TL_ANY_SOLID, pickuper);

	// make sure we have something picked up
	if (pickuper.pickedupobject_hands == world)
		return;

	/*
	if ((trace_fraction != 1.0 || zg_insolid(pickupee)) && !(pickuper.health <= 0 || (pickupee.takedamage && pickupee.health <= 0) || pickupee.model == "")) {
		if (pickuper.flags & FL_CLIENT)
			sprint (pickuper, PRINT_HIGH, "Not enough room here\n");

		return;
	}
	*/

	// fix pickuper and pickupee
	remove (pickuper.pickupthink_hands);

#ifdef GW_ALLOW_PICKUP_ITEM
	if (pickupee.flags & #FL_ITEM) {
		if (pickuper.health <= 0 || toss == 2) {
			pickupee.movetype = 10;
			pickupee.velocity_z = pickupee.velocity_z + 10;
		}
		else if (ZG_ItemType(pickupee) == 1) {
			ZG_FireItem (pickupee);
			if (pickupee.orig_origin != '0 0 0')
				pickupee.origin = pickupee.orig_origin;
			//pickupee.orig_origin = '0 0 0';
			pickupee.nextthink = time + 30;
			pickupee.mdl = pickupee.model;
			pickupee.model = string_null;
			pickupee.think = ZG_ammobox_regen;
			pickupee.th_fireball = pickupee.touch;
			pickupee.touch = SUB_Null;
			//dremove(pickupee);
		}
		else {
			pickupee.movetype = 10;
			pickupee.velocity = v_forward * 700;
		}

		pickuper.owner = pickuper._oldowner;
		pickuper.pickedupobject_hands = world;
		if (pickuper.health > 0) {
			oldself = self;
			self = pickuper;
			W_SetCurrentAmmo ();
			self = oldself;

			if (pickuper.weaponmodel == "progs/v_blight.mdl")
			{
				pickuper.weaponframe = 0;
			}

			sound(pickuper,#CHAN_WEAPON,"misc/null.wav",1,#ATTN_NORM);
			sound(pickuper,#CHAN_MISC,"misc/ffbeep.wav",0.1,#ATTN_STATIC);

			pickupee.dest2_x = time;
		}
		return;
	}
#endif

	if (pickupee.classname == "player")
		ZG_ReleasePlayer(pickuper, pickupee, toss); // STAL: Neo's grab
	else if (toss == 1) {
		pickupee.velocity = v_forward * 500;

		if (pickupee.oldmovetype != #MOVETYPE_FLY && pickupee.oldmovetype != #MOVETYPE_FLYMISSILE)
			pickupee.velocity = pickupee.velocity + v_up * 200;
	} else
		pickupee.velocity_z = pickupee.velocity_z + 10;	// *

	// before we reset owner, check if we're inside him
	if (pickupee.classname != "player") // STAL
	if (InSolid(pickupee)) {
		oldself = self;
		self = pickupee;
		self.velocity = '0 0 0';
		pickuper.owner = pickupee;
		droptofloor ();
		self = oldself;
	}

	pickuper.owner = pickuper._oldowner;
	pickupee.movetype = pickupee.oldmovetype;

	pickupee.pickedupobject_hands = world;			// *

	pickuper.pickedupobject_hands = world;

	// reset weaponmodel
	if (pickuper.health > 0) {
		TeamFortress_SetSpeed(pickuper); // STAL: a heavy building put down
		oldself = self;
		self = pickuper;
		W_SetCurrentAmmo ();
		self = oldself;

		if (pickuper.weaponmodel == "progs/v_blight.mdl")
		{
			pickuper.weaponframe = 0;
		}

		sound(pickuper,#CHAN_WEAPON,"misc/null.wav",1,#ATTN_NORM);
		sound(pickuper,#CHAN_MISC,"misc/ffbeep.wav",0.1,#ATTN_STATIC);

		pickupee.dest2_x = time;
	}
};


void (entity pickuper) zg_pickup =
{
	local entity thinker;

	trace_ent = zg_findtarget (pickuper);

	if (!trace_ent)
		return;

	// make sure we're not already picking something up
	if (pickuper.pickedupobject_hands != world)
		return;
	if (pickuper.zg_carrier != world)
		return; // STAL: Neo holds us

/*
	// check if there's nothing within reach
	if (trace_fraction == 1.0 || trace_ent.solid == SOLID_BSP || trace_ent == world || trace_ent.movetype == MOVETYPE_NONE) {
		if (pickuper.flags & FL_CLIENT)
			sprint (pickuper, PRINT_HIGH, "There's nothing there to pickup\n");

		return;
	}
*/

	// check if it's too heavy
	/*
	if (trace_ent.size_x > 32 || trace_ent.size_y > 32) {
		if (pickuper.flags & FL_CLIENT)
			sprint (pickuper, PRINT_HIGH, "It's too heavy to lift\n");

		return;
	}
	*/

	if (trace_ent.classname == "player") // STAL: Neo's grab
	{
		zg_drop (trace_ent, 2); // whatever he was carrying
		trace_ent.zg_carrier = pickuper;
		trace_ent.zg_holdend = time + #ZG_HOLD_TIME;
	}

	// setup pickuper and pickupee
	pickuper._oldowner = pickuper.owner;			// *
	pickuper.owner = trace_ent;					// *

	trace_ent.oldmovetype = trace_ent.movetype;
	trace_ent.movetype = #MOVETYPE_FLY;
	trace_ent.pickedupobject_hands = trace_ent;		// * for knowing if it's picked up, FIXME: need to somehow know the pickuper entity
	if (trace_ent.classname == "player")
		trace_ent.pickedupobject_hands = world; // STAL: his own gun's slot

	//ORIGINAL CODE -> trace_ent.flags = trace_ent.flags - #FL_ONGROUND;	// *
	trace_ent.flags = trace_ent.flags - (trace_ent.flags & #FL_ONGROUND); // January 2024

	// fire the onpickup event on the pickupee
	//if (trace_ent.onpickup)
	//	trace_ent.onpickup (pickuper, trace_ent);


	pickuper.pickedupobject_hands = trace_ent;
	TeamFortress_SetSpeed(pickuper); // STAL: a sentry gun or tesla is heavy
	if (trace_ent.classname == "player")
		TeamFortress_SetSpeed(trace_ent); // STAL: no walking while held

	// OfN - January 2024 - Store original angles of the entity being picked up
	trace_ent.dest1 = trace_ent.angles;
	trace_ent.dest2 = vectoangles(trace_ent.origin - pickuper.origin);

	//trace_ent.dest2_y = trace_ent.angles_y - pickuper.angles_y; // SPOIKE
	if (trace_ent.classname == "building_sentrygun" || trace_ent.classname == "building_miniturret")
		trace_ent.dest2_y = trace_ent.waitmin - pickuper.angles_y;
	else
		trace_ent.dest2_y = trace_ent.angles_y - pickuper.angles_y; // SPOIKE

	trace_ent.dest2_x = time;
//	trace_ent.dest2 = vectoangles(pickuper.origin - trace_ent.origin);
	// End January 2024

	sound(pickuper,#CHAN_MISC,"misc/ffact.wav",0.1,#ATTN_STATIC);

	// create the thinker
	thinker = spawn ();
	thinker.owner = pickuper;

	thinker.nextthink = time + 0.01;			// TODO: raise this?
	thinker.think = zg_think;

	pickuper.pickupthink_hands = thinker;

#ifdef GW_ALLOW_PICKUP_ITEM
	if (trace_ent.flags & #FL_ITEM) {
		if (/*!trace_ent.orig_origin || */trace_ent.orig_origin == '0 0 0') {
			//bprint(2, "setting orig origin!\n");
			trace_ent.orig_origin = trace_ent.origin;
		}
	}
#endif
};


// STAL: from PlayerPreThink: moves a player Neo holds; a throw ends on landing
void () ZG_CarriedPreThink =
{
	local entity c;
	local vector zgdest;
	local float zgreach;

	if (self.zg_thrown)
	if (self.flags & #FL_ONGROUND)
	if (time > self.zg_thrown + 0.2)
		self.zg_thrown = 0;

	c = self.zg_carrier;
	if (c == world)
		return;
	if (c.pickedupobject_hands != self || !c.is_connected)
	{
		self.zg_carrier = world; // the hold ended without zg_drop
		if (self.movetype == #MOVETYPE_FLY)
			self.movetype = self.oldmovetype;
		TeamFortress_SetSpeed(self);
		return;
	}
	makevectors (c.v_angle);
	zgreach = zg_getpickupdist(self);
	zgdest = (c.origin + '0 0 16') + v_forward * zgreach;
	self.velocity = c.velocity + (zgdest - self.origin) * 10;
	self.flags = self.flags - (self.flags & #FL_ONGROUND);
};

// STAL: TeamFortress_SetSpeed's factor for the zero gravity gun
float (entity p) ZG_SpeedFactor =
{
	local entity held;

	if (p.zg_carrier != world)
		return 0; // held by Neo
	if (!skillset_neo)
		return 1;
	held = p.pickedupobject_hands;
	if (held.classname == "building_sentrygun" || held.classname == "building_tesla")
		return #ZG_HEAVY_SPEED;
	return 1;
};

// STAL: a thrown player killed by the fall is the thrower's frag
entity (entity targ, entity attacker) ZG_ThrowKiller =
{
	if (attacker != world || targ.deathtype != "falling")
		return attacker;
	if (!targ.zg_thrown || time > targ.zg_thrown + 10 || !targ.zg_thrower.is_connected)
		return attacker;
	targ.deathtype = "";
	deathmsg = #DMSG_ZG_THROW;
	return targ.zg_thrower;
};

void (entity pickuper, float toss) zg_togglepickup =
{
	if (pickuper.pickedupobject_hands == world)
		zg_pickup (pickuper);
	else
		zg_drop (pickuper, toss);
};

#ifdef GW_ALLOW_PICKUP_ITEM
// XavioR: ok lets have fun with the Grav Gun shall we? HL2-esque GG-ness!
void () ZG_ExplosiveTouch;

// Returns what type of item it is that we're trying to pick up..
// 0 - non-pickupable
// 1 - an ammo box (explosive)
// 2 - health (can be tossed to allies)
float (entity test) ZG_ItemType =
{
	if (test.model == "maps/b_shell1.bsp" || test.model == "maps/b_shell0.bsp"
		|| test.model == "maps/b_nail1.bsp" || test.model == "maps/b_nail0.bsp"
		|| test.model == "maps/b_rock1.bsp" || test.model == "maps/b_rock0.bsp"
	//if (HALLOWEEN || HALLOWEEN2)
	//{
	//	|| test.model == "progs/pumpkin.mdl"
	//}
		|| test.model == "maps/b_batt1.bsp" || test.model == "maps/b_batt0.bsp" )
		return 1;
	if (test.model == "maps/b_bh25.bsp" /*|| test.model == MODEL_HEALTH_TEN
		|| test.model == MODEL_HEALTH_HUNDRED */|| test.model == "progs/player.mdl")// || test.whatmodel > -1)
		return 2;

	return 0;
};

void(entity pickupee) ZG_FireItem = 
{
	if (pickupee.model == "" || !pickupee.model)
		return;
	//sound(self, 1, "weapons/launch.wav", 1, 1);
	//KickPlayer(-2, self);
	newmis = spawn();
	newmis.owner = self;
	newmis.movetype = #MOVETYPE_BOUNCE;
	newmis.solid = #SOLID_BBOX;//2;
	newmis.classname = "pipebomb";

	newmis.weapon = 5;
	newmis.classname = "grenade";
	newmis.skin = 1;
	newmis.touch = ZG_ExplosiveTouch;
	newmis.nextthink = time + 2.5;

	makevectors(self.v_angle);
	if (self.v_angle_x)
	{
		newmis.velocity = v_forward * 1200 + v_up * 200 + crandom() * v_right * 10 + crandom() * v_up * 10;
	}
	else
	{
		newmis.velocity = aim(self, 10000);

		newmis.velocity = newmis.velocity * 1200;

		newmis.velocity_z = 200;
	}
//	newmis.avelocity = '300 300 300';
	newmis.angles = vectoangles(newmis.velocity);
	newmis.think = ZG_ExplosiveTouch;
	setmodel(newmis, pickupee.model);
	setsize(newmis, '0 0 0', '0 0 0');
	setorigin(newmis, pickupee.origin);
};

void () ZG_ExplosiveTouch =
{
	local float damg;

	if ((pointcontents (self.origin) == #CONTENT_SKY))//-6.000000))
	{
		dremove (self);
		return;
	}

	damg = (300 + (random () * 20));
	deathmsg = self.weapon;

	if (other.health)
	{
		TF_T_Damage (other, self, self.owner, damg, 0, #TF_TD_EXPLOSION);
	}
	T_RadiusDamage (self, self.owner, 250, other);
	self.origin = (self.origin - (8 * normalize (self.velocity)));
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);//23);
	WriteByte (#MSG_MULTICAST, #TE_EXPLOSION);
	WriteCoord (#MSG_MULTICAST, self.origin_x);
	WriteCoord (#MSG_MULTICAST, self.origin_y);
	WriteCoord (#MSG_MULTICAST, self.origin_z);
	multicast (self.origin, #MULTICAST_PHS);
	//BecomeExplosion ();
	dremove (self);
};

void () ZG_ammobox_regen =
{
	self.touch = self.th_fireball;
	if (self.orig_origin != '0 0 0') {
		self.origin = self.orig_origin;
		//self.orig_origin = '0 0 0';
	}
	SUB_regen();
};
#endif
#endif
