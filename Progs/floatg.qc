/*=======================================================//
// floatg.QC - CustomTF 3.2.OfN           - 02/06/2023 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This QC contains all the floating gibs/heads code
---------------------------------------------------------//
 The floating gibs/heads can be enabled/disabled in case
 that it induces lag or other issues. I've tried to code
 this as pro as I can. I have my doubts this code would
 apply permanently for normal games...
=========================================================*/

// Bobbing settings
#define FG_BOBBING_STEPS        20 // Max = 255, as we encode this into a byte
#define FG_BOB_MIN              -5
#define FG_BOB_MAX              0

// Floating field bitflags
//2nd byte of the .floatg_flags float entity field, for floating stuff
#define FG_BITFLAG_INLIQUID        1
#define FG_BITFLAG_PHASE           2

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For the gib entity:
-------------------

.floatg_flags      - Contains the information needed to maintain the floating gib/head
	(1st byte) Contains the step into the sine we are on the floating bobbing movement
	(2nd byte) Several flags, see above
.pos1               - Position when touched liquids or some relevant event location

================================================================================================*/

// Forward declarations
void() FG_think;
void() BobMe;
float(entity thing) FG_InLiquid;

//==============================================================================================
// Bitwise operations on our dedicated field - .floatg_flags

float(entity thing) GetBobbing =
{
	return GetByte1(thing.floatg_flags);
};

void(entity thing, float val) SetBobbing =
{
	thing.floatg_flags = AssignByte1(thing.floatg_flags, val);
};

float(entity thing) GetInLiquid =
{
	return GetByte2(thing.floatg_flags) & #FG_BITFLAG_INLIQUID;
};

void(entity thing, float val) SetInLiquid =
{
	local float tmp;

	tmp = GetByte2(thing.floatg_flags);

	if (val)
		tmp = tmp | #FG_BITFLAG_INLIQUID;
	else
		tmp = tmp - (tmp & #FG_BITFLAG_INLIQUID);

	thing.floatg_flags = AssignByte2(thing.floatg_flags, tmp);
};

float(entity thing) GetPhase =
{
	return GetByte2(thing.floatg_flags) & #FG_BITFLAG_PHASE;
};

void(entity thing, float val) SetPhase =
{
	local float tmp;

	tmp = GetByte2(thing.floatg_flags);

	if (val)
		tmp = tmp | #FG_BITFLAG_PHASE;
	else
		tmp = tmp - (tmp & #FG_BITFLAG_PHASE);

	thing.floatg_flags = AssignByte2(thing.floatg_flags, tmp);
};

//==============================================================================================
// Called on throwgib/head to set thing's think and nextthink to appropriate values

void(entity thing) FG_Set =
{
	#ifdef FLOATING_TEST
	float_gibs = #TRUE;
	#endif

	if (float_gibs)
	{
		thing.nextthink = time + 0.1;
		thing.think = FG_think;
		
		if (thing.classname == "gib")
			thing.ltime = RandomFutureRange(#MIN_GIB_TIME, #MAX_GIB_TIME);

		if (thing.classname == "monster_head" || thing.classname == "headout")
			thing.ltime = RandomFutureRange(#MIN_HEAD_TIME,#MAX_HEAD_TIME);

		thing.floatg_flags = 0; // Initialize our stuff, important if we coming from a bodyque item

		local float tmpf;
		tmpf = FG_InLiquid(thing);
		SetInLiquid(thing, tmpf);

		thing.pos1 = thing.origin;
		//thing.t_width = #TRUE; Commented out in June 2023
	}
	else
	{
		if (thing.classname == "player" || thing.classname == "bodyque") // player heads on player ent
			return;
		
		EntNextRange(thing,#MIN_GIB_TIME,#MAX_GIB_TIME);
		thing.think = SUB_Remove;
		thing.ltime = time;

		if (thing.classname == "monster_head" || thing.classname == "headout")
			EntNextRange(thing,#MIN_HEAD_TIME,#MAX_HEAD_TIME);
	}
};

//====================================================================================================
// Main think subroutine for gibs/heads when floating is enabled

void() FG_think =
{
	self.nextthink = time + 0.1;

	if (self.ltime < time && self.classname != "bodyque" && self.classname != "player")
	{
		dremove(self);
		return;
	}

	local float in_liquid, velvec, cont;
	in_liquid = FG_InLiquid(self);

	if (in_liquid || self.movetype == #MOVETYPE_FLY || self.movetype == #MOVETYPE_NONE)
	{
		if (!GetInLiquid(self) && !GetPhase(self)) // Gone into water/liquid?
		{
			//sound(self,#CHAN_AUTO,"misc/h2ohit1.wav",1,#ATTN_NORM);
			self.pos1 = self.origin;
			self.#coolflag = "";
			//self.t_width = #TRUE; // Count as first stop, to be able to be kicked
		}
			
		velvec = vlen(self.velocity);

		if (velvec < 1 && self.movetype == #MOVETYPE_BOUNCE)
		{
			self.velocity = '0 0 0';
			self.movetype = #MOVETYPE_FLY;
			SetPhase(self, #TRUE);
		}
		else if (self.movetype == #MOVETYPE_FLY)
		{
			self.velocity_z = self.velocity_z + 12;
			self.velocity_z = bound(0, self.velocity_z, 60);

			cont = pointcontents(self.origin + '0 0 6');  // was 5
			if (cont == #CONTENT_EMPTY || cont == #CONTENT_SOLID)
			{
				self.velocity_z = 0;
				self.movetype = #MOVETYPE_NONE;
				self.pos1 = self.origin;
				self.t_width = #TRUE; // Added June 2023
			}
		}
		else
		{
			self.velocity = self.velocity *0.65;
		}

		if (self.movetype == #MOVETYPE_NONE)
			BobMe();
	}
	else if (GetInLiquid(self) && !GetPhase(self))
	{
		self.movetype = #MOVETYPE_BOUNCE;
		self.#coolflag = #STRFLAG_COOL;
	}

	SetInLiquid(self, in_liquid);
};

//========================================================================================================
// Bobbing movement for floating self

void() BobMe =
{
	local vector finalpos;
	local float curbob;

	curbob = GetBobbing(self);

	curbob = curbob + 1;

	if (curbob >= #FG_BOBBING_STEPS)
		curbob = 0;

	finalpos = self.pos1;
	finalpos_z = finalpos_z + getwave(curbob/#FG_BOBBING_STEPS,#GWAVE_USEMINMAX,#FG_BOB_MIN, #FG_BOB_MAX, 0,0,0);

	setorigin(self, finalpos);

	SetBobbing(self, curbob);
};

//========================================================================================================
// Returns TRUE if thing is in liquid/s

float(entity thing) FG_InLiquid =
{
	local float testf;

	testf = pointcontents(thing.origin);

	if (testf == #CONTENT_WATER)
		return #TRUE;
	if (testf == #CONTENT_SLIME)
		return #TRUE;
	if (testf == #CONTENT_LAVA)
		return #TRUE;

	return #FALSE;	
};

//====================================================================================================
// Used for testing, throws a gib based on player aiming

#ifdef FLOATING_TEST
void() ThrowGibTest =
{
	newmis = spawn();
    newmis.origin = self.origin;
		// April 2021 - Hackish fix for turretized sentryguns throwgibs

	makevectors(self.v_angle);

	newmis.velocity = v_forward * 1200;
	
	setmodel (newmis, "progs/gib2.mdl");
	setsize (newmis, '0 0 0', '0 0 0');
	
	newmis.movetype = #MOVETYPE_BOUNCE;
	newmis.solid = #SOLID_NOT;
	newmis.avelocity_x = crandom()*600;
	newmis.avelocity_y = crandom()*600;
	newmis.avelocity_z = crandom()*600;
	
	newmis.frame = 0;
	newmis.flags = 0;

    //if (makecool)
    //{
        newmis.#coolflag = #STRFLAG_COOL;
        newmis.classname = "gib";
    //}
    
    //if (gibskin)
    //    newmis.skin = gibskin;
    
    //if (gibkgs)
    //{
        newmis.touch = gib_touch;
        newmis.solid = #SOLID_TRIGGER;
        newmis.has_fieldgen = 3;
        newmis.team_no = self.team_no;
    //}
    //else
      //  newmis.solid = #SOLID_TRIGGER;
    
	// June 2023
	FG_Set(newmis);
	
};
#else
void() ThrowGibTest = {};
#endif