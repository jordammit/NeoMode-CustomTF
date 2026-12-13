/*=======================================================//
// aagun.QC - CustomTF 3.2.OfN            - 14/08/2024 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains all the Anti-Air gun related routines
---------------------------------------------------------//
 I've tried to be conservative on the mega code supplied
 by Aberrant, I don't understand fully how it works so
 possible bugs or glitches ahead...
=========================================================*/


#ifdef AAGUN_ENABLED
// Added on August 2024
.void() th_weapon;
.float check_ok;
.void() oldthink;
.float flags2;
.vector proj_ofs;

// From control.pqc

void () reset_mangle =
{
	SUB_CalcAngleMove (self.mangle, 10, SUB_Null);
};

void () control_return =
{
	if ((self.goalentity.classname != "catapult"))
	{
		self.goalentity.oldthink = SUB_Null;
		self.goalentity.think = reset_mangle;
		self.goalentity.nextthink = (time + 0);
	}
	if (self.check_ok)
	{
		//self.enemy.oldweapon = 0; COMMENTED OUT IN AUGUST 2024 BY OFTEN
		self.enemy.th_weapon = W_SetCurrentAmmo;
		stuffcmd (self.enemy, "r_drawviewmodel 1\n");
		self.check_ok = 0;
		self.enemy = world;
	}
};

void () control_touch =
{
	local vector org;
	local vector dir;
	local float fire_range;

	if ((self.tfstate & 4096))
	{
		return;
	}
	if (other.is_feigning)
	{
		centerprint (other, "You must stop feigning to fire gun\n");
		return;
	}
	/*if ((other.is_squating == 1))
	{
		centerprint (other, "You must stand to fire gun\n");
		return;
	}*/
	if (other.hook_out)
	{
		centerprint (other, "You must stand to fire gun\n");
		return;
	}
	if ((other.current_menu == 15))
	{
		centerprint (other, "You must stop building to fire gun\n");
		return;
	}
	/*if ((((other.classname != "player") || other.Aircraft_Owner) || (other.probe_active == 1)))
	{
		return;
	}*/ // REPLACED WITH BELOW in August 2024 by often
	if (other.classname != "player")
	{
		return;
	}
	if (other.health <= 0)
		return;
	if (other.playerclass == #PC_UNDEFINED)
		return;
	if (other.penance_time > time)
		return;
	if (other.done_custom & #CUSTOM_BUILDING)
		return;	

	if (((self.enemy != world) && (other != self.enemy)))
	{
		return;
	}
	if (((self.goalentity.health <= 0) && self.health))
	{
		self.think = SUB_Remove;
		self.nextthink = (time + 0);
		return;
	}
	other.attack_finished = (time + 0.100000);
//		There is no ammo_aagun property for players in MegaTF:United
//	if ((other.ammo_aagun <= 0))
//	{
//		centerprint (other, "Out of ammo!\n");
//		other.weaponmode = 0;
//		return;
//	}
	if (self.enemy.button0)
	{
//		other.ammo_aagun = (other.ammo_aagun - 1);
//		self.currentammo = self.ammo_aagun;
	}
	if ((other.classname == "player"))
	{
		other.weaponframe = 0;
		other.th_weapon = SUB_Null;
		//other.aagun = 1; // TOCHECK: COMMENTED ON AUGUST 2024 by Often
		stuffcmd (other, "r_drawviewmodel 0\n");
		self.check_ok = 1;
	}
	if ((self.enemy != other))
	{
		centerprint (other, "You're in control!\n");
	}
	self.enemy = other;
	self.goalentity.enemy = self;
	makevectors (self.enemy.v_angle);
	org = self.enemy.origin + self.enemy.proj_ofs;
	dir = normalize (v_forward);
	traceline (org, (org + (dir * 10000)), 0, self.enemy);
	org = self.goalentity.origin + self.goalentity.proj_ofs;
	fire_range = vlen ((org - trace_endpos));
	if ((fire_range > 3 /* was 250 Aberrant*/))
	{
		dir = normalize ((trace_endpos - org));
		if ((self.enemy.button0 && (self.goalentity.th_weapon != SUB_Null)))
		{
			self.goalentity.think = self.goalentity.th_weapon;
			self.goalentity.nextthink = (time + 0);
		}
		self.goalentity.view_ofs = trace_endpos;
		dir = vectoangles (dir);
		self.goalentity.angles = dir;
		self.goalentity.angles_z = (dir_z / 10);
		if ((self.goalentity.think != self.goalentity.th_weapon))
		{
			if ((self.enemy.button0 && (self.goalentity.th_weapon != SUB_Null)))
			{
				self.goalentity.think = self.goalentity.th_weapon;
				self.goalentity.nextthink = (time + 0);
			}
		}
	}
	self.think = control_return;
	self.nextthink = (time + 0.100000);
};

void () trigger_control_find_target =
{
	if (!self.target)
	{
		objerror ("Nothing to control!\n");
	}
	self.goalentity = find (world, targetname, self.target);
	if (self.goalentity.takedamage)
	{
		self.health = 1;
	}
	if (!self.goalentity)
	{
		objerror ("Could not find target\n");
	}
	self.goalentity.mangle = self.goalentity.angles;
};

void () trigger_control =
{
	self.solid = 1;
	self.movetype = 0;
	self.model = string_null;
	setmodel (self, string_null);
	setsize (self, '-15.000000 -15.000000 -15.000000', '15.000000 15.000000 15.000000');
	self.enemy = world;
	self.touch = control_touch;
	self.ltime = time;
	InitTrigger ();
	self.think = trigger_control_find_target;
	self.nextthink = (time + 1);
};


// From aagun.pqc
float AA_GUN_HEALTH =			450;
float AA_GUN_ROF =			0.15;

.float aagun_nextfire;

/*void () AC_FireVulcan;
void () FireMisBolt;
void () FireFlaBolt;
*/
void () BalBoltTouch =
{
	local vector dir;

	if (other.takedamage)
	{
		if (((other != self.goalentity) && (self.velocity != '0.000000 0.000000 0.000000')))
		{
			self.goalentity = other;
			deathmsg = 65;
			dir = normalize (self.velocity);
			traceline ((self.origin - (dir * 25)), (self.origin + (dir * 25)), 0, self);
			T_Damage (other, self, self.owner.enemy.enemy, 25);
			remove (self);
		}
	}
};

// OfN - August 2024
#define AAGUN_BULLETSPEED   2000 // Original mega is 1000
#define AAGUN_BULLETDMG      120 // Too much?

void() AAGun_Bullets_touch =
{
	if (other.takedamage && other.health > 0)
	{
		TF_T_Damage(other, self, self.owner.enemy, #AAGUN_BULLETDMG, #TF_TD_DIRECT, #TF_TD_SHOT);
		SpawnBloodEx(self.origin, 0, 10);
	}
	else
	{
		//if (pointcontents(self.origin) != #CONTENT_SKY) // NOT NEEDED?
		SpawnSpikeHit(self.origin, 0.5);
	}

	GuerillaMineSweep(self.origin);

	dremove(self);
};

void () FireBalBolt =
{
	local vector org;

	if (self.aagun_nextfire > time)
		return;
	self.aagun_nextfire = time + AA_GUN_ROF;
	Attack_Finished (0.5);
	newmis = spawn ();
	newmis.owner = self;
	makevectors (self.angles);
	org = (self.origin + self.proj_ofs) + v_forward;
	sound (self.enemy, 1, "weapons/aagun.wav", 1, 1);
	newmis.velocity = (normalize ((self.view_ofs - org)) * #AAGUN_BULLETSPEED);//original mega-> 1400);	// used to be 1000
	traceline (org, (org + newmis.velocity), 0, self);
	if (((trace_ent != self.goalentity) && self.goalentity.health))
	{
		newmis.velocity = (normalize ((((self.goalentity.absmin + self.goalentity.absmax) * 0.500000) - org)) * #AAGUN_BULLETSPEED);
	}
	newmis.movedir = normalize (newmis.velocity);
	newmis.movetype = 9;
	newmis.solid = 5;
	//newmis.thingtype = 2; COMMENTED ON AUGUST 2024 by often
	newmis.touch = AAGun_Bullets_touch;//SUB_Remove;//ACspike_touch; replaced with sub_remove by often
	newmis.angles = vectoangles (newmis.velocity);
	newmis.avelocity_z = 500;
	newmis.dmg = self.dmg;
	newmis.goalentity = newmis;
	self.team_no = self.team_no;
	self.classname = "aagun";
	// Added by OfN
	newmis.think = SUB_Remove;
	newmis.nextthink = time + 10;
	// End OfN
	//deathmsg = 65; COMMENTED ON AUGUST 2024 by often
	setmodel (newmis, "progs/bullet.mdl");
	setsize (newmis, '0.000000 0.000000 0.000000', '0.000000 0.000000 0.000000');
	setorigin (newmis, org);
};
//void (...) AdvanceFrame = #63; 

void () ballista_fire =
{
	if ((self.frame == 2))
	{
		sound (self, 1, "weapons/ballista.wav", 1, 1);
	}
	else
	{
		if ((self.frame == 4))
		{
			FireBalBolt ();
		}
		else
		{
			if ((self.frame == 15))
			{
				sound (self, 1, "weapons/ballwind.wav", 1, 1);
			}
		}
	}
//	if (cycle_wrapped)	// useless statement? (i'm probably missing some btf code..)
//	{
//		self.frame = 0;
//		self.last_attack = time;
//		self.think = SUB_Null;
//	}
};

void () ballista_think =
{
	local entity targ;
	local float pitchmod;
	local float checklooped;
	local float bestdist;
	local float lastdist;
	local vector my_pitch;
	local vector ideal_pitch;

	if (((!self.enemy || !visible (self.enemy)) || !(self.enemy.flags2 & 8)))
	{
		targ = world;
		self.enemy = world;
		bestdist = 9999;
		while (!checklooped)
		{
			targ = find (targ, classname, "player");
			visible (targ);
			if ((visible (targ) && (targ.flags2 & 8)))
			{
				lastdist = vlen ((targ.origin - self.origin));
				if ((lastdist < bestdist))
				{
					bestdist = lastdist;
					self.enemy = targ;
				}
			}
			if ((targ == world))
			{
				checklooped = 1;
			}
		}
	}
	if (self.enemy)
	{
		enemy_yaw = vectoyaw ((self.enemy.origin - self.origin));
		makevectors (self.angles);
		my_pitch = normalize (v_forward);
		ideal_pitch = normalize ((self.enemy.origin - self.origin));
		ideal_pitch = vectoangles (ideal_pitch);
		if ((ideal_pitch_z > my_pitch_z))
		{
			if (((ideal_pitch_z - my_pitch_z) > self.count))
			{
				pitchmod = self.count;
			}
			else
			{
				pitchmod = ideal_pitch_z - my_pitch_z;
			}
			self.angles_z = pitchmod;
		}
		else
		{
			if ((ideal_pitch_z < my_pitch_z))
			{
				if (((my_pitch_z - ideal_pitch_z) > self.count))
				{
					pitchmod = self.count;
				}
				else
				{
					pitchmod = my_pitch_z - ideal_pitch_z;
				}
				self.angles_z = pitchmod;
			}
		}
	}
	self.nextthink = (self.ltime + 0.100000);
	self.think = ballista_think;
};

void () item_rlgun =
{

	precache_model ("progs/bullet.mdl");		//temp
	precache_sound ("weapons/aagun.wav");		//temp

	precache_model ("progs/minit.mdl");
	self.solid = 0;
	setmodel (self, "progs/minit.mdl");
	setsize (self, '-16.000000 -16.000000 -20.000000', '16.000000 16.000000 16.000000');
	droptofloor (/*0, 0*/);
	self.oldorigin = self.angles;
	self.th_weapon = FireBalBolt;
/*if (self.spawnflags & 1)
	{
	self.th_weapon = FireMisBolt;
	}
	else if (self.spawnflags & 2)
	{
	self.th_weapon = FireFlaBolt;
	}*/
	self.proj_ofs = '0.000000 0.000000 10.000000';
	self.view_ofs = '0.000000 0.000000 10.000000';
};

void () item_aagun =
{
	//BTF_Precache ();

precache_sound("weapons/ballista.wav");
precache_sound("weapons/ballwind.wav");

	precache_model ("progs/bullet.mdl"); // STAL backport: FireBalBolt sets it
	precache_sound ("weapons/aagun.wav");
	precache_model ("progs/minit.mdl");
	self.solid = 0;
	setmodel (self, "progs/minit.mdl");
	setsize (self, '-16.000000 -16.000000 -20.000000', '16.000000 16.000000 16.000000');
//	droptofloor (/*0, 0*/);
	self.oldorigin = self.angles;
	self.proj_ofs = '0.000000 0.000000 10.000000';
	self.view_ofs = '0.000000 0.000000 10.000000';
	self.th_weapon = FireBalBolt;
/*if (self.spawnflags & 1)
	{
	self.th_weapon = FireMisBolt;
	}
	else if (self.spawnflags & 2)
	{
	self.th_weapon = FireFlaBolt;
	}*/
/*
	self.th_die = aagun_die;
	self.th_pain = aagun_dmg;
	if (!self.health)
		self.health = AA_GUN_HEALTH;
*/
};

//=====================================================================================================
// OfN - August 2024 obituaries

void(entity targ, entity attacker) AAGun_Obits =
{
	local float teammate;
	local string tstr;

	teammate = Teammate(targ, attacker.enemy); // Teammate takes entities

	if (targ.classname == "drone")
	{
		if (attacker.enemy.classname != "player")
			bprint(#PRINT_MEDIUM, targ.real_owner.netname, "'s drone is taken down by some Anti-Air gun fire\n");
		else
		{
			bprint(#PRINT_MEDIUM, targ.real_owner.netname, "'s drone is taken down by ", attacker.enemy.netname,"'s Anti-Air gun fire\n");

			if (!teammate)
				Give_Frags_Out(attacker.enemy, targ, 1, 0, 1, 1, attacker.enemy, targ);
			else
				Give_Frags_Out(attacker.enemy, targ, -1, 0, 1, 1, attacker.enemy, targ);
		}
	}
	else if (attacker.enemy.classname != "player" && !IsBuilding(targ))
	{
		if (targ.classname == "monster_turret")
			return;

		bprint(#PRINT_MEDIUM, targ.netname, " gets riddled by some Anti-Air gun fire\n");
	}
	else if (targ.classname == "player")
	{
		if (targ == attacker.enemy)
		{
			bprint(#PRINT_MEDIUM, targ.netname, " kills himself with an Anti-Air gun\n");
			Give_Frags_Out(attacker.enemy, targ, -1, 0, 1, 1, attacker.enemy, targ);
			return;
		}

		bprint(#PRINT_MEDIUM, targ.netname, " is riddled by ", attacker.enemy.netname, "'s Anti-Air gun fire\n");

		if (!teammate)
			Give_Frags_Out(attacker.enemy, targ, 1, 0, 1, 1, attacker.enemy, targ);
		else
			Give_Frags_Out(attacker.enemy, targ, -1, 0, 1, 1, attacker.enemy, targ);
	}
	else if (IsMonster(targ))
	{
		tstr = GetMonsterName(targ);

		bprint(#PRINT_MEDIUM, "The ", tstr, " ", targ.netname, " is killed by ", attacker.enemy.netname, "'s Anti-Air gun fire\n");

		if (!teammate)
			Give_Frags_Out(attacker.enemy, targ, 1, 0, 1, 1, attacker.enemy, targ);
		else
			Give_Frags_Out(attacker.enemy, targ, -1, 0, 1, 1, attacker.enemy, targ);
	}
	else if (IsBuilding(targ))
	{
		tstr = GetBuildingName(targ);
		
		if (attacker.enemy.classname != "player")
		{
			if (targ.classname != "monster_turret")
				bprint(#PRINT_MEDIUM, targ.real_owner.netname, " 's ", tstr, " is destroyed by some Anti-Air gun fire\n");
			
			return;
		}		

		if (targ.classname == "monster_turret")
			bprint(#PRINT_MEDIUM, tstr, " is destroyed by ", attacker.enemy.netname, "'s Anti-Air gun fire\n");
		else
			bprint(#PRINT_MEDIUM, targ.real_owner.netname, "'s ", tstr, " is destroyed by ", attacker.enemy.netname, "'s Anti-Air gun fire\n");

		if (!teammate)
			Give_Frags_Out(attacker.enemy, targ, 1, 0, 1, 1, attacker.enemy, targ);
		else
			Give_Frags_Out(attacker.enemy, targ, -1, 0, 1, 1, attacker.enemy, targ);
	}
};
#endif
