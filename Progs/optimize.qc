/*======================================================
	OPTIMIZE.QC 		Custom TeamFortress v2.1	
	(c) Craig Hauser				10/4/00
========================================================
This has the optimizations that I have done, basically if
I saw something similar being run in multi places I made
a function and put it here.
======================================================*/
float (entity targ, entity check) visible2;
float (entity targ, entity check) visible2x;
float(entity targ, entity inflictor, entity attacker, float damage, float T_flags, float T_AttackType) TF_T_Damage;

// WK: These probably belong in Optimize.qc anyway -- and I cleaned them up a bit
// KK: are team_no's current teammates
// PZ: modified for Neo mode
float(entity targ, entity attacker) Teammate =
{
	// Neo mode
		if (neo) return Neo_teammate(targ, attacker);

	local float teammask;

	if ( !targ.team_no ) return #FALSE;
	if ( targ.team_no == attacker.team_no ) return #TRUE;
	if ( number_of_teams < 3 ) return #FALSE;

	if		( targ.team_no == 1 ) teammask = 1;
	else if ( targ.team_no == 2 ) teammask = 2;
	else if ( targ.team_no == 3 ) teammask = 4;
	else if ( targ.team_no == 4 ) teammask = 8;

	if		( attacker.team_no == 1 && (friends1_mask & teammask)) return #TRUE;
	else if ( attacker.team_no == 2 && (friends2_mask & teammask)) return #TRUE;
	else if ( attacker.team_no == 3 && (friends3_mask & teammask)) return #TRUE;
	else if ( attacker.team_no == 4 && (friends4_mask & teammask)) return #TRUE;

	return #FALSE;
};

//WK 5-15-08 Cleans up a lot of the teammate code introduced with Neo mode
//It looks to see if the targ's .team_no matches the number (float) in att_team_no
float(entity targ, float att_team_no) Teammate2 =
{
	local float result;
	temp_e.team_no = att_team_no;
	result = Teammate(targ, temp_e);
	return result;
};

//WK 5-15-08 Put all spy team check code under one roof
//Targ is the possible spy we're checking if it matches attacker
//TODO: Should we make it check all four combinations of .team_no and .undercover_team? Unclear.
float(entity targ, entity attacker) UndercoverTeammate =
{
	local float result;
	temp_e.team_no = targ.undercover_team;
	result = Teammate(temp_e,attacker);
	return result;
};

//WK 5-15-08 Returns true if we're playing a normal 2 team map of TF, such as Well6 or Rock2
// Returns false if we're on a specialty map like hunted or a 4 team map like 4square or whatever
// Some of my code only works in normal TF maps
float () NormalTF =
{
	if (neo || number_of_teams != 2 || (team1maxplayers > 0 && team1maxplayers < 32) || (team2maxplayers > 0 && team2maxplayers < 32)) 
		return #FALSE;
	return #TRUE;
};

//==============================================================
// Gizmo - used to check if an entity is in anyway partially or completely inside anything solid

entity	solidTestEntity;

/*
===============
RemoveTestEntity

Gizmo -
This is just used to remove the test entity after
half a second, to avoid create and removing a bunch
of entities and causing the server's sv.num_edicts to
increase a great deal.
===============
*/
void() RemoveTestEntity = {
	solidTestEntity = world;
	remove( self );
};

/*
===============
InSolid

Gizmo -
Checks if the entity is inside the world or another entity.
===============
*/
float( entity ent ) InSolid = {
	local entity	oself;
	local vector	oldownerorg, oldorg, neworg;
	local float		ret;

	// 2/28/08: since we can't use ent.owner as the owner for solidTestEntity.owner, link ent.owner out of the way
	if ( ent.owner != world ) {
		oldownerorg = ent.owner.origin;
		ent.owner.origin_z = ent.owner.origin_z + ent.owner.maxs_z * 2;
		setorigin( ent.owner, ent.owner.origin + '0 0 200' );
	}

	// don't spam a bunch of entity spawn() and remove() calls if this is called often
	if ( !solidTestEntity ) {
		solidTestEntity = spawn();
		solidTestEntity.think = RemoveTestEntity;
	}

	solidTestEntity.nextthink = time + 0.6;

	solidTestEntity.owner = ent;
	solidTestEntity.solid = #SOLID_SLIDEBOX;
	solidTestEntity.movetype = #MOVETYPE_STEP;
	//solidTestEntity.flags = #FL_FLY;
	solidTestEntity.flags = #FL_ONGROUND | #FL_PARTIALGROUND;
	setsize (solidTestEntity, ent.mins, ent.maxs);
	setorigin (solidTestEntity, ent.origin);

// check if we're inside something
	oself = self;
	self = solidTestEntity;

	oldorg = solidTestEntity.origin;
	ret = walkmove (0, 0);
	neworg = solidTestEntity.origin;
	setorigin (solidTestEntity, oldorg);

	if (oldorg != neworg && !droptofloor())
		ret = #FALSE;

	self = oself;

	// set origin back to normal if needed
	if ( ent.owner != world )
		setorigin( ent.owner, oldownerorg );

	// make sure the test entity can't interact with anything now
	solidTestEntity.solid = #SOLID_NOT;
	solidTestEntity.movetype = #MOVETYPE_NONE;
	solidTestEntity.owner = world;

	return !ret;
};

//==============================================================

//checks client passed into and returns true if valid used for sents etc
//entity looking at, entity thats looking, (0-1) checks visible, (0-range) checks range, (0-1) do special tesla checks, (0-1) should check for ceasefire
float(entity targ, entity checker, float chkvis, float chkrng, float istesla, float chkcease) Pharse_Client =
{
		if (targ.classname != "player")
			return #FALSE;
#ifdef QUAKE_WORLD // culled by KK. was QUAKE_WORLD
		if (chkcease)
			/*if (infokey(world,"ceasefire")=="on")
				return #FALSE;*/
			if (ceasefire)
				return #FALSE;
#endif
		if (targ.playerclass == #PC_UNDEFINED)
			return #FALSE;
		if (targ.done_custom & #CUSTOM_BUILDING)
			return #FALSE;
		if (targ.health <= 0)
			return #FALSE;
		if (!targ.is_connected)
			return #FALSE;
		if (targ.is_cameraviewing)
			return #FALSE;

		if (teamplay) {
			if (Teammate(targ, checker)) {
				if (istesla) {
					if (!(checker.tf_items & #NIT_SECURITY_CAMERA)) //CH Cyto's idea
						return #FALSE;
				} else {
					return #FALSE;
				}
			}
			if (UndercoverTeammate(targ,checker))
			{
				if (istesla)
				{
					//- OfN jammer only for scanner -// nope
					if (!(checker.tf_items & #NIT_AUTOID) || targ.cutf_items & #CUTF_JAMMER)
					//if (!(checker.tf_items & #NIT_AUTOID))
						return #FALSE;
				}
				else
				{						
					if (! (checker.classname == "building_sensor" && checker.all_active & #IMPROVED_FOUR)) 
						return #FALSE;

					// - OfN return #FALSE;
				}
			}
		}
		if (targ == checker.real_owner)
		{
			if (istesla)
			{
				if (!(checker.tf_items & #NIT_SECURITY_CAMERA)) //CH Cyto's idea
					return #FALSE;
			} else
			{
				return #FALSE;
			}
		}
		if (targ.is_feigning)
		{
			if (istesla)
			{
				if (!(checker.tf_items & #NIT_AUTOID))
					return #FALSE;
			}
			else //if (checker.classname != "monster_army") - OfN soldiers cant detect feigning spies now
			{
				return #FALSE;
			}
		}
		if (targ.flags & #FL_NOTARGET)
			return #FALSE;
		if (targ.items & #IT_INVISIBILITY && (checker.classname != "building_sensor")) //|| checker.classname != "monster_army"))
			return #FALSE;
		if (HasJobAndBits(targ, #JOB_THIEF, #JOB_ACTIVE | #JOB_FULL_HIDE))
		{
			if (istesla)
			{
				//- OfN jammer only for scanner -// nope
				if (!(checker.tf_items & #NIT_AUTOID) || targ.cutf_items & #CUTF_JAMMER)
				//if (!(checker.tf_items & #NIT_AUTOID))
					return #FALSE;
			}
			else if (checker.classname != "building_sensor")// && checker.classname != "monster_army" && checker.classname != "monster_demon1")
				return #FALSE;
		}
		if (chkvis && checker.classname == "building_sentrygun" && !(checker.tf_items & #NIT_TURRET)) // - OfN - hackish fix for sentry gun targetting
		{
			if (!visible2x(targ,checker)) // - OfN - hackish fix for sentry gun targetting
				return #FALSE;
		}
		else if (chkvis)
			if (!visible2(targ,checker))
				return #FALSE;
		if (chkrng)
		{
			local float r;
			
			r = vlen(targ.origin - checker.origin);
			if (r > chkrng)
				return #FALSE;
		}
	return #TRUE;
};
//gives entity passed into number of frags passed
//entity gets frag, entity gave frag, give this many frags, (0-1) log frags, 1=real_frag 2=frag, (0-1) checks real_frag, (0-1) check frag vamp (takes from targ)

void(entity atk, entity targ, float numfrags, float fraggetlog, float howgive, float chkreal, entity inflictor, entity real_target) Give_Frags_Out =//float chkvamp) Give_Frags_Out =
{
/*
local string st;
bprint(#PRINT_HIGH, "atk:");
bprint(#PRINT_HIGH, atk.classname);
bprint(#PRINT_HIGH, " targ:");
bprint(#PRINT_HIGH, targ.classname);
bprint(#PRINT_HIGH, " Frag:");
st = ftos(numfrags);
bprint(#PRINT_HIGH, st);
bprint(#PRINT_HIGH, " log:");
if (fraggetlog)
	bprint(#PRINT_HIGH, "yes");
else
	bprint(#PRINT_HIGH, "no");
bprint(#PRINT_HIGH, " howgive:");
if (howgive == 1)
	bprint(#PRINT_HIGH, "real_frags");
else if (howgive == 2)
	bprint(#PRINT_HIGH, "frags");
else
	bprint(#PRINT_HIGH, "ERROR");
bprint(#PRINT_HIGH, " real:");
if (chkreal)
	bprint(#PRINT_HIGH, "yes");
else
	bprint(#PRINT_HIGH, "no");
bprint(#PRINT_HIGH, " vamp:");
if (chkvamp)
	bprint(#PRINT_HIGH, "yes");
else
	bprint(#PRINT_HIGH, "no");
bprint(#PRINT_HIGH, "\n");
*/
	if (atk.classname == "monster_army")
	{
		atk.frags = atk.frags + numfrags;
		atk.real_frags = atk.real_frags;
	}
	else
	{
		if (howgive == 2)
			atk.frags = atk.frags + numfrags;
		else if (howgive == 1)
			atk.real_frags = atk.real_frags + numfrags;
		else
			bprint(#PRINT_HIGH, "Error in Give_Frags_Out!\n");
			
		#ifdef QUAKE_WORLD
			/*if (fraggetlog)
			{
				logfrag (targ, atk);
			}*/
			if (howgive != 2 && !fraggetlog) // January 2023
			LogFragEx(inflictor, real_target, numfrags);
		#endif

		/*if (chkvamp)
		{
			if (teamplay & #TEAMPLAY_VAMPIRE)
			{
				targ.real_frags = targ.real_frags - numfrags;
				if (!(toggleflags & #TFLAG_TEAMFRAGS))
					targ.frags = targ.real_frags;
			}
		}*/	
	
		if (chkreal)
		{
			if (!(toggleflags & #TFLAG_TEAMFRAGS))
			{
				atk.frags = atk.real_frags;
			}
		}
	}
};
//replaces det guns
//classname to find, entity checking, (0-1) check for ownership
void(string search, entity person, float chkown, float type) Find_And_Dmg =
{
	local entity te;
	
	te = find(world, classname, search);
	
	if (type)
	{
		while (te)
		{
			if (chkown)
			{
				if (te.real_owner == person && type & te.dont_do_triggerwork)
					TF_T_Damage(te, world, world, te.health+100, 0, 0);
			}
			else
			{
				if (type & te.dont_do_triggerwork)
					TF_T_Damage(te, world, world, te.health+100, 0, 0);
			}
			te = find(te, classname, search);
		}
		
		return;
	}

	while (te)
	{
		if (chkown)
		{
			if (te.real_owner == person)
				TF_T_Damage(te, world, world, te.health+100, 0, 0);
		}
		else
		{
			TF_T_Damage(te, world, world, te.health+100, 0, 0);
		}
		te = find(te, classname, search);
	}
};

float () isMelee =
{
	if (self.current_weapon == #WEAP_AXE || self.current_weapon == #WEAP_SPANNER || self.current_weapon == #WEAP_MEDIKIT)
		return #TRUE;
	else
		return #FALSE;
};

/*
==========================================================================
OfN - Optimize what?

---------------------------
Bit/Byte/Decimal reference:
---------------------------
1  1 1
2  2 2
3  3 4
4  4 8
5  5 16 
6  6 32
7  7 64
8  8 128

9  1 256
10 2 512
11 3 1024
12 4 2048
13 5 4096
14 6 8192
15 7 16384
16 8 32768

17 1 65536
18 2 131072
19 3 262144
20 4 524288
21 5 1048576
22 6 2097152
23 7 4194304
24 8 8388608
---------------------------------
QuakeC floats are all 24-bit wide
So, we can use 3 bytes on them !!
---------------------------------

Functions to handle multiple integers (byte wide) on a single float:
==========================================================================
*/

//==========================================
// Retrieval of byte values

float (float value) GetByte1 =
{
	return value & 255;
};

float (float value) GetByte2 =
{
	local float res;

	res = value & 65280;
	res = res / 256;
	
	return res;
};

float (float value) GetByte3 =
{
	local float res;

	res = value & 16711680;
	res = res / 65536;
	
	return res;
};

//=======================================
// Transform values into different bytes

float (float value) MakeByte2 =
{
	value = floor(value);
	if (value < 0)
		value = 0;
	if (value > 255)
		value = 255;
	return value * 256;
};

float (float value) MakeByte3 =
{
	value = floor(value);
	if (value < 0)
		value = 0;
	if (value > 255)
		value = 255;
	return value * 65536;
};

//=====================================
// Assign value to different bytes

float (float targetval, float value) AssignByte1 =
{
	value = floor(value);
	if (value < 0)
		value = 0;
	if (value > 255)
		value = 255;
	targetval = targetval - (targetval & 255);
	targetval = targetval + value;

	return targetval;
};

float (float targetval, float value) AssignByte2 =
{
	targetval = targetval - (targetval & 65280);
	targetval = targetval + MakeByte2(value);

	return targetval;
};

float (float targetval, float value) AssignByte3 =
{
	targetval = targetval - (targetval & 16711680);
	targetval = targetval + MakeByte3(value);

	return targetval;
};

//===============================================================================
// Special bitfield handling for warlock's .demon_blood float
// bit usage is: 6 bits (hearts) -> 10 bits (meat) -> 8 bits (heads)
// so the 3rd value doesnt require special functions

float(float value) GetWarlock1 =
{
	return value & 63;
};

float(float value) GetWarlock2 =
{
	local float res;

	res = value & 65472;
	res = res / 64;
	
	return res;    
};

float (float value) MakeWarlock2 =
{
	value = floor(value);
	if (value < 0)
		value = 0;
	if (value > 1023)
		value = 1023;
	return value * 64;
};

float(float targetval, float value) AssignWarlock1 =
{
	value = floor(value);
	if (value < 0)
		value = 0;
	if (value > 63)
		value = 63;

	targetval = targetval - (targetval & 63);
	targetval = targetval + value;

	return targetval;
};

float(float targetval, float value) AssignWarlock2 =
{
	targetval = targetval - (targetval & 65472);
	targetval = targetval + MakeWarlock2(value);

	return targetval;
};

//==============================================================
// Returns the power of 2 corresponding to the given integer

float(float input) itob =
{
	if (input == 1) return 1;
	if (input == 2) return 2;
	if (input == 3) return 4;
	if (input == 4) return 8;
	if (input == 5) return 16;
	if (input == 6) return 32;
	if (input == 7) return 64;
	if (input == 8) return 128;
	if (input == 9) return 256;
	if (input == 10) return 512;
	if (input == 11) return 1024;
	if (input == 12) return 2048;
	if (input == 13) return 4096;
	if (input == 14) return 8192;
	if (input == 15) return 16384;
	if (input == 16) return 32768;
	if (input == 17) return 65536;
	if (input == 18) return 131072;
	if (input == 19) return 262144;
	if (input == 20) return 524288;
	if (input == 21) return 1048576;
	if (input == 22) return 2097152;
	if (input == 23) return 4194304;
	if (input == 24) return 8388608;

	return 0;
};

//=====================================================================================
// prozac backport (2026-12-08): bitwise, range and random helpers from modern prozac OPTIMIZE.QC,
// copied as written. Prototypes are in defs.qc.

//===========================================================================================
// Constructs a 24 bit integer from 3 byte components

float(float byte1, float byte2, float byte3) ConstructFromBytes =
{
	local float result;

	result = 0;

	byte1 = floor(byte1);
	byte1 = bound(0, byte1, 255);
	byte2 = floor(byte2);
	byte2 = bound(0, byte2, 255);
	byte3 = floor(byte3);
	byte3 = bound(0, byte3, 255);

	result = AssignByte1(result, byte1);
	result = AssignByte2(result, byte2);
	result = AssignByte3(result, byte3);

	return result;
};

//===========================================================================================
// Advanced QuakeC! ^_^ Using a .float fields as parameters on the following 2 functions

void(entity ent, .float floatfield, float numbyte, float val) PutByte =
{
	val = floor(val);
	val = bound(0, val, 255);

	if (numbyte == 1)
		ent.floatfield = AssignByte1(ent.floatfield,val);
	else if (numbyte == 2)
		ent.floatfield = AssignByte2(ent.floatfield,val);
	else if (numbyte == 3)
		ent.floatfield = AssignByte3(ent.floatfield,val);
	else
		RPrint("Bug: Wrong byte number in PutByte()!\n");
};

float(entity ent, .float floatfield, float numbyte) GetByte =
{
	local float result;
	
	if (numbyte == 1)
		result = GetByte1(ent.floatfield);
	else if (numbyte == 2)
		result = GetByte2(ent.floatfield);
	else if (numbyte == 3)
		result = GetByte3(ent.floatfield);
	else
		RPrint("Bug: Wrong byte number in GetByte()!\n");
	
	return bound(0, result, 255);
};

//=================================================================================
// The following addresses the lack of << and >> binary operators in QuakeC

float(float val, float bits) BinaryLeft = // Move to MSB
{
	bits = floor(bits);
	
	if (bits <= 0) return val;
	
	bits = bound(1, bits, 23);
	val = floor(val);

	local float counter, result;
	counter = 0;
	result = val;

	while (counter < bits)
	{
		result = result - (result & 8388608);
		result = result * 2;
		counter = counter + 1;
	}

	return result;
};

float(float val, float bits) BinaryRight = // Move to LSB
{
	bits = floor(bits);
	
	if (bits <= 0) return val;
	
	bits = bound(1, bits, 23);
	val = floor(val);

	local float counter, result;
	counter = 0;
	result = val;

	while (counter < bits)
	{
		result = result - (result & 1);
		result = result / 2;
		counter = counter + 1;
	}

	return result;
};

//================================================================================================
// Powerful bit shifting of entity float fields, negative "bits" moves to LSB, positive to MSB

void(entity ent, .float floatfield, float bits) DisplaceField =
{
	bits = floor(bits);
	if (!bits) return;

	bits = bound(-23, bits, 23);

	if (bits < 0)
	{
		bits = fabs(bits);
		ent.floatfield = BinaryRight(ent.floatfield, bits);
	}
	else
		ent.floatfield = BinaryLeft(ent.floatfield, bits);	
};

//================================================================================
// Traditionally returning the same as above on a normal float value...

float(float inval, float bits) DisplaceFloat =
{
	bits = floor(bits);
	if (!bits) return inval;

	inval = floor(inval);
	inval = fabs(inval);

	bits = bound(-23, bits, 23);

	if (bits < 0)
	{
		bits = fabs(bits);
		return BinaryRight(inval, bits);
	}
	else
		return BinaryLeft(inval, bits);	
};

//================================================================================================================
// Functions to get the 16 bit values reasonably positioned on floats (1st and 2nd byte & 2nd and 3rd byte)

float(float inval) GetFirstShort = // 1st and 2nd byte, so first 16 bits
{
	return inval & 65535;
};

float(float inval) GetSecondShort = // 2nd and 3rd byte combined into a 16 bit short
{
	return BinaryRight(inval, 8) & 65535;
};

//=============================================================================================================
// Functions to store the same shorts into floats

float(float targetval, float val) PutFirstShort = // 1st and 2nd byte, so first 16 bits
{
	val = floor(val);
	val = bound(0, val, 65535);

	return (targetval - (targetval & 65535)) + val;
};

float(float targetval, float val) PutSecondShort = // 2nd and 3rd byte combined into a 16 bit short
{
	val = floor(val);
	val = bound(0, val, 65535);

	val = BinaryLeft(val, 8);

	return (targetval - (targetval & 16776960)) + val;
};

//==========================================================================================================
// Along with warlock ones, probably the craziest, get and store the 2 possible 12-bits values on floats

float(float inval) GetFirstNibble =
{
	return inval & 4095;
};

float(float inval) GetSecondNibble =
{
	return BinaryRight(inval, 12) & 4095;
};

float(float targetval, float val) PutFirstNibble =
{
	val = floor(val);
	val = bound(0, val, 4095);

	return (targetval - (targetval & 4095)) + val;
};

float(float targetval, float val) PutSecondNibble =
{
	val = floor(val);
	val = bound(0, val, 4095);

	val = BinaryLeft(val, 12);

	return (targetval - (targetval & 16773120)) + val;
};

//===========================================================================================
// Construct a 24 bit integer from 2 given 12 bit nibbles

float(float nibble1, float nibble2) ConstructFromNibbles =
{
	local float result;

	result = 0;

	result = PutFirstNibble(result, nibble1);
	result = PutSecondNibble(result, nibble2);

	return result;
};

//================================================================================================================================
// OfN April 2021 - After reinventing the wheel for 2 decades and repeating a lot, I've added the following utility functions...

float(float minval, float maxval, float minref, float maxref, float refvalue, float modeflags) TranslateRange =
{
	// we take value as reversed? 
	if (modeflags & #TR_MODE_REVERSED)
	{
		local float tmpf;
		tmpf = minval;
		minval = maxval;
		maxval = tmpf;
		// TOCHECK: Should we reverse ref range values instead of these? unclear...
	}

	local float range, partial, rndfactor;
	
	// get the random factor if enabled, if not, make it an irrelevant 1
	rndfactor = 1;
	if (modeflags & #TR_MODE_RNDFACTOR)
		rndfactor = random();

	range = maxref - minref;

	// explicitly bound reference value if specified as mode flag
	if (modeflags & #TR_MODE_BOUNDVAL)
		refvalue = bound(minref, refvalue, maxref);

	// anticipate divide-by-zero error
	if (range == 0)
		partial = 0;
	else
		partial = (refvalue - minref) / range;

	// Should the following be added?
	//if (!(modeflags & #TR_MODE_REVERSED))
	//	partial = 1 - partial;

	return minval + (maxval - minval)*partial*rndfactor;
};

float(float minval, float maxval) RandomRange =
{
	return minval + (maxval - minval)*random();
};

float(float minval, float maxval) RandomFutureRange =
{
	return time + minval + (maxval - minval)*random();
};

void(entity ent, float minval, float maxval) EntNextRange =
{
	ent.nextthink = time + minval + (maxval - minval)*random();
};

void(float minval, float maxval) SelfNextRange =
{
	self.nextthink = time + minval + (maxval - minval)*random();
};

float(float minval, float addval) RandomAdd =
{
	return minval + addval*random();
};

float(float minval, float addval) RandomFutureAdd =
{
	return time + minval + addval*random();
};

void(entity ent, float minval, float addval) EntNextAdd =
{
	ent.nextthink = time + minval + addval*random();
};

void(float minval, float addval) SelfNextAdd =
{
	self.nextthink = time + minval + addval*random();
};

float(float minval, float maxval, float pos) PosRange =
{
	return minval + (maxval - minval)*pos;
};

float(float minv, float value, float maxv) bound =
{
	if (value < minv)
		return minv;
	if (value > maxv)
		return maxv;

	return value;
};

float(float v1, float v2) minvalue =
{
	if (v1 < v2)
		return v1;
	
	return v2;
};

float(float v1, float v2) maxvalue =
{
	if (v1 > v2)
		return v1;
	
	return v2;
};

//====================================================================================================
// Returns a float corresponding to the distance between 2 entities

float(entity e1, entity e2) DistanceBetween =
{
	local float res;

	res = vlen(e1.origin - e2.origin);

	return res;
};

//===============================================================================================================
// Calculates the direction a projectile should lead to, predicting position of enemy given its velocity

vector(vector org, vector enorg, vector envel, float speedm) LeadShot =
{
	local float t;
	local vector d, result;
	
	t = vlen(enorg - org) / speedm;
	d = enorg + t * envel;

	result = normalize(d - org);

	return result;
};

//=====================================================================================
// Lightning effect only sent to one client

void(entity client, vector start, vector end, float ltype) ClientEntLightning =
{
	local float lkind;
	local entity te;

	if (ltype == 1)
		lkind = #TE_LIGHTNING1;
	else if (ltype == 2)
		lkind = #TE_LIGHTNING2;
	else if (ltype == 3)
		lkind = #TE_LIGHTNING3;
	else
	{
		lkind = #TE_LIGHTNING1;
		RPrint("Invalid lightning type on ClientEntLightning()!\n");
	}

	msg_entity = client;
	te = spawn();
	te.origin_x = start_x;
	te.origin_y = start_y;
	te.origin_z = start_z;
	WriteByte (#MSG_ONE, #SVC_TEMPENTITY);
	WriteByte (#MSG_ONE, lkind);
	WriteEntity (#MSG_ONE, te);
	WriteCoord (#MSG_ONE, te.origin_x);
	WriteCoord (#MSG_ONE, te.origin_y);
	WriteCoord (#MSG_ONE, te.origin_z);
	WriteCoord (#MSG_ONE, end_x);
	WriteCoord (#MSG_ONE, end_y);
	WriteCoord (#MSG_ONE, end_z);
	dremove(te);
};

// STAL: for a findradius loop: a camera stand-in becomes its player, who takes its place in the list
entity(entity ent) SwitchDummieInList =
{
	local entity nxt, plyr;
	local float isdum;

	isdum = IsDummie(ent);
	if (!isdum)
		return ent;

	nxt = ent.chain;
	plyr = SwitchDummie(ent);
	plyr.chain = nxt;

	return plyr;
};

//=======================================================================================
// Interpolates 2 direction vectors and normalizes result prior return

vector(vector vec1, vector vec2, float value) InterpolateDirs =
{
	local vector result;

	result = vec1 + (vec2 - vec1) * value;

	result = normalize(result);

	return result;
};

// STAL backport: from modern Prozac's particle.qc (STANDARD_PS is MULTICAST_PHS there)
void(vector org) SpawnKnightSpikeHit =
{
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_KNIGHTSPIKE);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS);
};

void(entity caster, vector start, vector end, float ltype) StdLightning =
{
	local float lkind;

	if (ltype == 1)
		lkind = #TE_LIGHTNING1;
	else if (ltype == 2)
		lkind = #TE_LIGHTNING2;
	else if (ltype == 3)
		lkind = #TE_LIGHTNING3;
	else
	{
		lkind = #TE_LIGHTNING1;
		RPrint("Invalid lightning type on StdLightning()!\n");
	}

	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, lkind);
	WriteEntity (#MSG_MULTICAST, caster);
	WriteCoord (#MSG_MULTICAST, start_x);
	WriteCoord (#MSG_MULTICAST, start_y);
	WriteCoord (#MSG_MULTICAST, start_z);
	WriteCoord (#MSG_MULTICAST, end_x);
	WriteCoord (#MSG_MULTICAST, end_y);
	WriteCoord (#MSG_MULTICAST, end_z);
    multicast (start, #MULTICAST_PHS);
};

//=======================================================================================================
// Extended random function to enhance precission with fractioned processing (results on a bell curve)

float(float passes) PRandom =
{
	local float result, counter, fraction;

	passes = rint(passes);

	if (passes <= 1)
		return random();

	result = 0;
	fraction = 1 / passes;
	counter = 0;

	while (counter < passes)
	{
		result = result + random() * fraction;
		counter = counter + 1;
	}

	return result;
};

//=======================================================================================================
// Same shit, but returns a -1 to 1 instead, ala crandom() (results on a bell curve as more iterations in)

float(float passes) CPRandom =
{
	local float result, counter, fraction;

	passes = rint(passes);

	if (passes <= 1)
		return random() * 2 - 1;

	result = 0;
	fraction = 1 / passes;
	counter = 0;

	while (counter < passes)
	{
		result = result + random() * fraction;
		counter = counter + 1;
	}

	result = result * 2 - 1;

	return result;
};

//==================================================================================================================
// Counts the bits present on a float, limited by the argument supplied

float(float val, float numbits) CountBits =
{
	if (!val || !numbits)
		return 0;

	local float counter, result;
	counter = 1;
	result = 0;

	while (counter < numbits + 1)
	{
		if (val & itob(counter))
			result = result + 1;

		counter = counter + 1;
	}

	return result;
};

//======================================================================
// FAVOR (proficiency)                            ]STALLION[ 2026-Dec-08
// Wherever chance decides between a good and a bad outcome for a
// player, a Favor holder effectively rolls twice and keeps the better
// result. If both sides of a contest have Favor, it cancels out.
//======================================================================

float(entity p) HasFavor =
{
	if (!skillset_neo)
		return #FALSE;
	if (p.classname != "player")
		return #FALSE;
	if (p.cutf2_items & #CUTF2_FAVOR)
		return #TRUE;

	return #FALSE;
};

// Chance of the bad outcome for p, adjusted for Favor on either side.
// opp is whoever benefits from p's bad outcome (world if nobody).
float(entity p, entity opp, float badchance) FavorBadVs =
{
	local float pf, of;

	pf = HasFavor(p);
	of = HasFavor(opp);

	if (pf == of)
		return badchance; // neither has Favor, or both do

	if (pf)
		return badchance * badchance; // p rolls twice, keeps the better

	return 1 - (1 - badchance) * (1 - badchance); // opp rolls twice against p
};

float(entity p, float badchance) FavorBad =
{
	local float c;

	c = FavorBadVs(p, world, badchance);
	return c;
};

// Rolls the dice: TRUE when the bad outcome for p happens.
float(entity p, entity opp, float badchance) FavorBadRoll =
{
	local float c, r;

	c = FavorBadVs(p, opp, badchance);
	r = random();

	if (r < c)
	{
		Award_Chance(p, #TRUE); // STAL: luck awards
		return #TRUE;
	}

	Award_Chance(p, #FALSE);
	return #FALSE;
};

//===================================================================
// Non-conditional broadcast of the standard explosion

void(vector org) StdExplosion =
{
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_EXPLOSION);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS); // STAL: modern Prozac STANDARD_PS
};

#define TESLABEAM_PART_HEIGHTNORMAL     30 // To be added to tesla coil entity origin
#define TESLABEAM_PART_HEIGHTTURRET     10 // To be added to tesla coil entity origin

#define FORCEFIELD_PART_HEIGHTOFFSET  13.9 // To be substracted from forcefield entity origin

// STAL backport: from modern Prozac's particle.qc (STANDARD_PS is MULTICAST_PHS there)
//==========================================================================
// Client-aware standard-mines particles explosion broadcast

void(vector org, float teamno) MineExplosion =
{
	setminprozac(0.25); // Minimum prozac version that understands
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_MINEEXPLOSION);
	WriteByte (#MSG_MULTICAST, teamno); // Team number determines explosion color on ProzacQW
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_PROZAC);

	// Non Prozac 0.25 - This will be sent to all non-prozac clients and Prozac clients below the threshold version (0.25)
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_EXPLOSION);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_NON_PROZAC);
};

// STAL backport: from modern Prozac's particle.qc (STANDARD_PS is MULTICAST_PHS there)
//=======================================================================
// Client-aware detpack particles explosions broadcast

void(vector org) DetpackExplosion =
{
	setminprozac(0.25); // Minimum ProzacQW version that understands this
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_DETPACKEXPLOSION);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_PROZAC);
	
	// Standard explosion for non-prozac clients
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_EXPLOSION);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_NON_PROZAC);

	// Shared LAVASPLASH effect for both prozacqw and non-prozacqw
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_LAVASPLASH);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS);
};

//=======================================================================
// Client-aware airstrike particles explosions broadcast

void(vector org) AirstrikeExplosion =
{
	setminprozac(0.25); // Minimum ProzacQW version that understands this
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_DETPACKEXPLOSION); // Like a detpack
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_PROZAC);
	
	// Standard explosion for non-prozac clients
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_EXPLOSION);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS | #MULTICAST_NON_PROZAC); // STAL backport: modern Prozac STANDARD_PS

	// Shared LAVASPLASH effect for both prozacqw and non-prozacqw
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_LAVASPLASH);
	WriteCoord (#MSG_MULTICAST, org_x);
	WriteCoord (#MSG_MULTICAST, org_y);
	WriteCoord (#MSG_MULTICAST, org_z);
	multicast (org, #MULTICAST_PHS); // STAL backport: modern Prozac STANDARD_PS
};

//============================================================================
// Client-aware tesla coil beam ray particle code

void(entity teslaent, vector start, vector end) TeslaBeam =
{
	setminprozac(0.36); // Implemented on ProzacQW from version 0.36 onwards..
	WriteByte(#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte(#MSG_MULTICAST, #TE_TESLABEAM);
	WriteByte(#MSG_MULTICAST, teslaent.real_owner.team_no);
	WriteCoord (#MSG_MULTICAST, start_x);
	WriteCoord (#MSG_MULTICAST, start_y);
	if (teslaent.tf_items & #NIT_TURRET)
		WriteCoord (#MSG_MULTICAST, start_z + #TESLABEAM_PART_HEIGHTTURRET);//10);
	else
		WriteCoord (#MSG_MULTICAST, start_z + #TESLABEAM_PART_HEIGHTNORMAL);//30);        
	WriteCoord (#MSG_MULTICAST, end_x);
	WriteCoord (#MSG_MULTICAST, end_y);
	WriteCoord (#MSG_MULTICAST, end_z);
	multicast (start, #MULTICAST_PVS | #MULTICAST_PROZAC);
	
	// Standard lightning effect for non prozac
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_MULTICAST, #TE_LIGHTNING2);
	WriteEntity (#MSG_MULTICAST, teslaent);
	WriteCoord (#MSG_MULTICAST, start_x);
	WriteCoord (#MSG_MULTICAST, start_y);
	if (teslaent.tf_items & #NIT_TURRET)
		WriteCoord (#MSG_MULTICAST, start_z + #TESLABEAM_PART_HEIGHTTURRET);//10);
	else
		WriteCoord (#MSG_MULTICAST, start_z + #TESLABEAM_PART_HEIGHTNORMAL);//30);        
	WriteCoord (#MSG_MULTICAST, end_x);
	WriteCoord (#MSG_MULTICAST, end_y);
	WriteCoord (#MSG_MULTICAST, end_z);
	multicast (start, #MULTICAST_PVS | #MULTICAST_NON_PROZAC);
};

//==============================================================================
// Client-aware forcefield sweep particle effect

void(entity tfield, float fx, float fy, float px, float px2, float py, float py2, float chancevisual) ForceFieldSweep =
{
	// New force field effect for 0.34 upwards
	setminprozac(0.34);
	WriteByte(#MSG_MULTICAST,#SVC_TEMPENTITY);
	WriteByte(#MSG_MULTICAST,#TE_FORCEFIELD);
	WriteByte(#MSG_MULTICAST,tfield.real_owner.team_no); // Send the team number too
	WriteCoord(#MSG_MULTICAST,px);
	WriteCoord(#MSG_MULTICAST,py);
	WriteCoord(#MSG_MULTICAST,tfield.origin_z - #FORCEFIELD_PART_HEIGHTOFFSET);//13.9);
	WriteCoord(#MSG_MULTICAST,px2);
	WriteCoord(#MSG_MULTICAST,py2);
	WriteCoord(#MSG_MULTICAST,tfield.origin_z - #FORCEFIELD_PART_HEIGHTOFFSET);//13.9);

	multicast(tfield.origin, #MULTICAST_PVS | #MULTICAST_PROZAC);
	
	// To avoid some overhead, only do visual lightning effect sometimes
	if (random() > chancevisual)
		return;

	// Original effect for non-prozac or pre-0.34
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
	
	if (random() > 0.5)
		WriteByte (#MSG_MULTICAST, #TE_LIGHTNING2);
	else
		WriteByte (#MSG_MULTICAST, #TE_LIGHTNING1);

	WriteEntity (#MSG_MULTICAST, tfield);

	if (random() > 0.5)
	{
		WriteCoord (#MSG_MULTICAST, fx);
		WriteCoord (#MSG_MULTICAST, fy);
		WriteCoord (#MSG_MULTICAST, tfield.origin_z - 12);
		WriteCoord (#MSG_MULTICAST, fx);
		WriteCoord (#MSG_MULTICAST, fy);
		WriteCoord (#MSG_MULTICAST, tfield.origin_z + 12);
	}
	else
	{
		WriteCoord (#MSG_MULTICAST, fx);
		WriteCoord (#MSG_MULTICAST, fy);
		WriteCoord (#MSG_MULTICAST, tfield.origin_z + 22);
		WriteCoord (#MSG_MULTICAST, fx);
		WriteCoord (#MSG_MULTICAST, fy);
		WriteCoord (#MSG_MULTICAST, tfield.origin_z - 2);
	}

	multicast (tfield.origin, #MULTICAST_PVS | #MULTICAST_NON_PROZAC); // July 2020 was MULTICAST_PHS
};

//========================================================================================================
// Blood splash Temp Entity effect broadcast for ProzacQW 0.43 client and upwards

void(vector where, float blood, float spread) BloodSplash =
{
	setminprozac(0.43); // Set version threshold
	WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
    WriteByte (#MSG_MULTICAST, #TE_BLOODSPLASH);
	WriteByte (#MSG_MULTICAST, blood);
	WriteByte (#MSG_MULTICAST, spread);
    WriteCoord (#MSG_MULTICAST, where_x);
    WriteCoord (#MSG_MULTICAST, where_y);
    WriteCoord (#MSG_MULTICAST, where_z);
	multicast (where, #MULTICAST_PVS | #MULTICAST_PROZAC); // Only send to compatible
};

//=====================================================================================================================
// Same thing but for spike particles instead, type 0.5 = 50% chance of kind, 0 = always normal, 1 = always superspike

void(vector where, float spiketype) SpawnSpikeHit =
{
    WriteByte (#MSG_MULTICAST, #SVC_TEMPENTITY);
    if (random() < spiketype)
        WriteByte (#MSG_MULTICAST, #TE_SUPERSPIKE);
    else
        WriteByte (#MSG_MULTICAST, #TE_SPIKE);
    WriteCoord (#MSG_MULTICAST, where_x);
    WriteCoord (#MSG_MULTICAST, where_y);
    WriteCoord (#MSG_MULTICAST, where_z);
    multicast (where, #MULTICAST_PVS);
};
