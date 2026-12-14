/*=======================================================//
// plasmag.QC - CustomTF 3.2.OfN          - 18/07/2020 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains most of the plasma gun source code
---------------------------------------------------------//
 The sounds are from Doom, modified by myself using the
 SoundForge sample editor. The models are from classic
 Quake 1 mods, several ones did use them...
=========================================================*/

// Plasma gun settings

#define PLASMAGUN_FASTFIRE_RATE   0.2
#define PLASMAGUN_TIME_COOLDOWN   0.8
#define PLASMAGUN_FAST_NUMBER     4
#define PLASMAGUN_DAMAGE         45

//-------------------------------------------------------//
// Function declarations                                 //
//-------------------------------------------------------//

void() T_PlasmaTouch;
float() PlasmaGun_CalculateCooldown;

//===============================================================
// Plasma gun related precache's

void() PlasmaGunPrecache =
{
	// Plasma gun related models
	precache_model("progs/pbullet.mdl");
	precache_model("progs/s_plasma.spr");
	precache_model("progs/v_plasma.mdl");

	// Plasma gun related sounds
	precache_sound("weapons/plasmht2.wav");
	precache_sound("weapons/dsplasma.wav");
};

//=============================================================
// Player has pressed attack while holding the plasma gun

void() FirePlasmaGun =
{
	// Make such that all previous attack code completes.
	if (!self.button0)
		{player_run ();return;}  // Complete any other attacks first.

	// If we have ran out of cells select another weapon
	if (self.ammo_cells < 1)
	{
		self.current_weapon = W_BestWeapon();
		W_SetCurrentAmmo();
		return;
	}

	local vector dir;

	#ifndef PLASMAGUN_TEST
	// Each plasma shot consumes 1 cell
	self.ammo_cells = self.ammo_cells - 1;
	#endif

	// Update current ammo display
	self.currentammo = self.ammo_cells;
	
	// If enough time passed since last shot reset frenzyness of the gun
	if (self.plasmatime < time - (PlasmaGun_CalculateCooldown() - 0.01))
		self.plasmacount = 0;
	
	// Remember last shot time
	self.plasmatime = time;

	if (self.plasmacount == #PLASMAGUN_FAST_NUMBER - 1) // Last shot in the group?
	{
		self.plasmacount = 0; // Reset group counter
		Attack_Finished(#PLASMAGUN_TIME_COOLDOWN); // Full wait
	}
	else // Didn't reach our max shots in the group yet
	{
		self.plasmacount = self.plasmacount + 1; // Increase counter
		Attack_Finished(#PLASMAGUN_FASTFIRE_RATE); // We are fast firing
	}

	// Start the player animation
	player_plasmagun1();

	// Spark muzzleflash
	MuzzleFlash(self);

	// Make plasma sound
	sound (self, #CHAN_WEAPON, "weapons/dsplasma.wav", 0.85, #ATTN_NORM);

	// Spawn the plasma projectile
	newmis = spawn();
	newmis.owner = self;
	newmis.movetype = #MOVETYPE_FLYMISSILE;
	newmis.solid = #SOLID_BBOX;
	newmis.takedamage = #DAMAGE_NO;

	// Make it rotate for a nice effect
	newmis.avelocity = '300 300 300'; 

	// Plasma is lit...
	newmis.effects = #EF_DIMLIGHT | #EF_BLUE;
		
	makevectors (self.v_angle);
	dir = v_forward;

	newmis.velocity = dir * 4200;
	newmis.angles = vectoangles(newmis.velocity);

	newmis.touch = T_PlasmaTouch;

	// Set newmis duration
	newmis.nextthink = time + 4;
	newmis.think = SUB_Remove;
	
	setmodel (newmis, "progs/pbullet.mdl"); 
	setsize (newmis, '0 0 0', '0 0 0');		
	//setorigin (newmis, self.origin + v_right*16 +dir - v_up);//'0 0 16');
	setorigin (newmis, self.origin + v_forward*8 + '0 0 10' + v_right*10);	
};

//=====================================================================
// Animated sprite for plasma hit

void() PlasmaSprite = [0, PlasmaSprite2] {MuzzleFlash(self);};
void() PlasmaSprite2 = [1, PlasmaSprite3] {};
void() PlasmaSprite3 = [2, PlasmaSprite4] {};
void() PlasmaSprite4 = [3, PlasmaSprite5] {};
void() PlasmaSprite5 = [4, PlasmaSprite6] {};
void() PlasmaSprite6 = [5, SUB_Remove] {};

//======================================================================
// Plasma shot did hit something

void() T_PlasmaTouch =
{
	// November 2023 - Remove if touches the sky
	if (pointcontents(self.origin) == #CONTENT_SKY)
	{
		dremove(self);
		return;
	}
	// End November 2023

	// Spawn the plasma sprite
	newmis = spawn();
	newmis.owner = self.owner;
	newmis.movetype = #MOVETYPE_NONE;
	newmis.solid = #SOLID_NOT;
	newmis.takedamage = #DAMAGE_NO;
	newmis.velocity = '0 0 0';
	setmodel(newmis,"progs/s_plasma.spr");
	setorigin(newmis,self.origin);
	newmis.think = PlasmaSprite;
	newmis.touch = SUB_Null;
	newmis.nextthink = time;

	// Make hitting plasma sound
	sound (newmis, #CHAN_WEAPON, "weapons/plasmht2.wav", 1, #ATTN_NORM);

	// If touching entity not regular BSP and takes damage
	if (other != world && other.takedamage)
	{
		deathmsg = #DMSG_PLASMAGUN; // Set death message
		TF_T_Damage(other, self, self.owner, #PLASMAGUN_DAMAGE, #TF_TD_NOKNOCK | #TF_TD_DONTGIB | #TF_TD_DIRECT, #TF_TD_ELECTRICITY);
	}
	else if (other.classname == "force_field") // Makes field explosion b4 removing it
        FieldEvent(other,self.origin,self);

	// Sweep out any mines at the point of impact
	GuerillaMineSweep(self.origin);

	// Remove original moving plasma
	dremove(self);
};

//========================================================================================
// Calculates the current cooldown time, mirrored from Attack_Finished() on weapons.qc 

float() PlasmaGun_CalculateCooldown =
{
	local float att_delay;
	att_delay = 1;
	
	if (self.tfstate & #TFSTATE_TRANQUILISED)
        att_delay = att_delay * 1.5;
    
    if (self.aura == #AURA_HASTE && self.#runes & #RUNE_SPEED)
        att_delay = att_delay * 0.5;
    else
    {
        if (self.aura == #AURA_HASTE)
            att_delay = att_delay * 0.75;
        else if (self.#runes & #RUNE_SPEED)
            att_delay = att_delay * 0.7;
    }

	return att_delay * #PLASMAGUN_TIME_COOLDOWN;
};
