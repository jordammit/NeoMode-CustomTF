/*=======================================================//
// ofnents.QC - CustomTF 3.2.OfN		   - 30/1/2001 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]				 //
=========================================================//
 Additional map entities along with their spawn functions
=========================================================*/

void() model_solid =
{
	if (self.mdl != "")
		precache_model(self.mdl);
	
	self.movetype = #MOVETYPE_NONE;
	self.solid = #SOLID_BBOX;
	
	setmodel (self, self.mdl);
	setsize(self, self.mins, self.maxs);
	setorigin(self, self.origin);
};

void() model_nonsolid =
{
	if (self.mdl != "")
		precache_model(self.mdl);
	
	self.movetype = #MOVETYPE_NONE;
	self.solid = #SOLID_NOT;
	
	setmodel (self, self.mdl);
	setorigin(self, self.origin);

	if (self.option != 0) return;

	makestatic (self); //CRASH This used to have no args. Possible?
};

// This is the .use for triggers
void() UseForOfNTriggers =
{
	if (!activator)
		return;
	//if (activator.classname != "player")
	//	return;	
	
	local entity oother;
	oother = other;
	
	other = activator;

	if (self.touch)
		self.touch();

	other = oother;	
};

void(void() touch_function) InitOfNTrigger =
{
	InitTrigger();

	self.touch = touch_function;

	if (self.spawnflags & #SPAWNFLAG_ONLYTARG) // Make it not touchable if only targetable...
		self.solid = #SOLID_NOT;

	self.use = UseForOfNTriggers; // Tocheck: does this cause any conflict or problem? and does it work? it looks like it!

	if (self.noise != "")
	{
		precache_sound(self.noise);

		if (!self.volume)
			self.volume = 1;
	}
};

void(entity targetplayer) TriggerNotifyAndEffects =
{
	if (self.message != "")
		sprint(targetplayer,#PRINT_HIGH,self.message);

	if (self.noise != "")
		sound(targetplayer,#CHAN_AUTO,self.noise,self.volume,#ATTN_NORM);
};

float(entity ent, float bastards) PlayerCanTrigger =
{
	if (ent.classname != "player") 
		return #FALSE;
	if (!ent.is_connected)
		return #FALSE;
	if (ent.health <= 0) // alive?
		return #FALSE;
	if (ent.done_custom & #CUSTOM_BUILDING) // ppl customizing
		return #FALSE;
	if (ent.playerclass == #PC_UNDEFINED) // observers
		return #FALSE;

	if (!bastards)
	if (other.penance_time > time)
		return #FALSE;

	return #TRUE;
};

//===================================================================================
// STAL backport: own name, the older triggers below keep theirs

void(entity targetplayer, float playsound) TriggerNotifyAndEffects2 =
{
    if (targetplayer.classname != "player") return; // November 2021
	
	if (self.#OfNTriggerMsg != "")
        sprint(targetplayer,#PRINT_HIGH,self.#OfNTriggerMsg);

    if (self.noise != "" && playsound == #TRUE)
	{
		if (self.classname == "trigger_broadcast_sound")
			sound(targetplayer,#CHAN_AUTO,self.noise,self.volume,self.option);
		else
			sound(targetplayer,#CHAN_AUTO,self.noise,self.volume,#ATTN_NORM);
	}

	if (self.spawnflags & #SPAWNFLAG_BFCLIENT)
		BackFlash(targetplayer, 1);//stuffcmd(targetplayer,"bf\n");

	/*if (self.message != "") // REDUNDANT, NOT NEEDED, Done in SUB_UseTargets();
		MidPriorityCenterPrint(targetplayer,self.message,"","","","","","");*/
};

//===================================================================================
// Does TF entity stuff for triggers, returns FALSE, if trigger should abort its effect

float() DoTFGoalWorkForTrigger =
{
	local entity te;

	if (!Activated(self,other))
	{
		// If an else goal should be activated, activate it
		if (self.else_goal != 0)
		{
			te = Findgoal(self.else_goal);
			if (te)
				DoResults(te, other, (self.goal_result & #TFGR_ADD_BONUSES));
		}

		return #FALSE;
	}

	return #TRUE;
};

//===================================================================================
// Returns TRUE if ent is a valid touching for the trigger

float(entity ent, float bastards, float onlyplayers, float alive) EntCanTrigger =
{
	// Watchout! Using self!
	if (self.spawnflags & #SPAWNFLAG_PLAYER)
		onlyplayers = #TRUE;

	if (alive)
	if (ent.health <= 0)
		return #FALSE;

	if (ent.classname == "player") 
    {
		if (!ent.is_connected)
			return #FALSE;
		//if (ent.health <= 0) // dead?
		//	return #FALSE;
		if (ent.done_custom & #CUSTOM_BUILDING) // ppl customizing
			return #FALSE;
		if (ent.playerclass == #PC_UNDEFINED) // observers
			return #FALSE;

		if (!bastards)
		if (ent.penance_time > time)
			return #FALSE;
	}
	else if (onlyplayers)
		return #FALSE;

    return #TRUE;
};

//===================================================================================

void() trigger_gravity_touch =
{
	if (!PlayerCanTrigger(other,#TRUE)) return;

	if (other.gravity != self.gravity)
	{
		TriggerNotifyAndEffects(other);
		other.gravity = self.gravity;
	}
};

void() trigger_gravity =
{
	InitOfNTrigger(trigger_gravity_touch);
};

void() trigger_alter_equip_touch =
{
	if (!PlayerCanTrigger(other,#FALSE)) return;

	local float itemid, counter, all;
	local entity oself;
	
	all = 0;
	counter = 0;

	if (self.#givenstuff1 | self.#givenstuff2 | self.#givenstuff3 | self.#givenstuff4 | self.#givenstuff5)
	{	
		if (self.#givenstuff1 && ((self.#givenstuff1 & other.#givenstuff1)!=self.#givenstuff1))
		{
			itemid = 1;

			while (itemid < 22)
			{
				if (self.#givenstuff1 & itob(itemid))
				if (GiveSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}		 

		if (self.#givenstuff2 && ((self.#givenstuff2 & other.#givenstuff2)!=self.#givenstuff2))
		{
			itemid = 25;

			while (itemid < 22 + 24)
			{
				if (self.#givenstuff2 & itob(itemid - 24))
				if (GiveSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}
		
		if (self.#givenstuff3 && ((self.#givenstuff3 & other.#givenstuff3)!=self.#givenstuff3))
		{
			itemid = 25+24;

			while (itemid < 22 + 24 + 24)
			{
				if (self.#givenstuff3 & itob(itemid - (24+24)))
				if (GiveSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}

		if (self.#givenstuff4 && ((self.#givenstuff4 & other.#givenstuff4)!=self.#givenstuff4))
		{
			itemid = 25+24+24;
			
			while (itemid < 22 + 24 + 24 + 24)
			{
				if (self.#givenstuff4 & itob(itemid - (24+24+24)))
				if (GiveSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}
		
		if (self.#givenstuff5 && ((self.#givenstuff5 & other.#givenstuff5)!=self.#givenstuff5))
		{
			itemid = 25+24+24+24;
			
			while (itemid < 22 + 24 + 24 + 24 + 24)
			{
				if (self.#givenstuff5 & itob(itemid - (24+24+24+24)))
				if (GiveSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}
		
		if (counter)
		{
			oself = self;
			self = other;
			UpdateWeaponItems();
			self = oself;
		}
	}
	
	if (self.#disabledstuff1 | self.#disabledstuff2 | self.#disabledstuff3 | self.#disabledstuff4 | self.#disabledstuff5)
	{
		all = counter;		  
		counter = 0;
		
		if (self.#disabledstuff1 && ((self.#disabledstuff1 & other.#disabledstuff1)!=self.#disabledstuff1))
		{
			itemid = 1;

			while (itemid < 22)
			{
				if (self.#disabledstuff1 & itob(itemid))
				if (StripSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}
		
		if (self.#disabledstuff2 && ((self.#disabledstuff2 & other.#disabledstuff2)!=self.#disabledstuff2))
		{
			itemid = 25;
			
			while (itemid < 22 + 24)
			{
				if (self.#disabledstuff2 & itob(itemid - 24))
				if (StripSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}

		if (self.#disabledstuff3 && ((self.#disabledstuff3 & other.#disabledstuff3)!=self.#disabledstuff3))
		{
			itemid = 25+24;
			
			while (itemid < 22 + 24 + 24)
			{
				if (self.#disabledstuff3 & itob(itemid - (24+24)))
				if (StripSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}
		
		if (self.#disabledstuff4 && ((self.#disabledstuff4 & other.#disabledstuff4)!=self.#disabledstuff4))
		{
			itemid = 25+24+24;
			
			while (itemid < 22 + 24 + 24 + 24)
			{
				if (self.#disabledstuff4 & itob(itemid - (24+24+24)))
				if (StripSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}

		if (self.#disabledstuff5 && ((self.#disabledstuff5 & other.#disabledstuff5)!=self.#disabledstuff5))
		{
			itemid = 25+24+24+24;

			while (itemid < 22 + 24 + 24 + 24 + 24)
			{
				if (self.#disabledstuff5 & itob(itemid - (24+24+24+24)))
				if (StripSpecificItem(other,itemid,#TRUE,#FALSE))
					counter = counter + 1;
				
				itemid = itemid + 1;
			}
		}

		if (counter)
		{
			oself = self;
			self = other;
			self.current_weapon = W_BestWeapon ();
			W_SetCurrentAmmo ();
			UpdateWeaponItems();
			self = oself;
		}
	}

	if ((counter + all) > 0)
		TriggerNotifyAndEffects(other);
};

void() trigger_alter_equip =
{	 
	InitOfNTrigger(trigger_alter_equip_touch);
};

void() trigger_restore_equip_touch =
{
	if (!PlayerCanTrigger(other,#FALSE)) return;

	if (RestoreOriginalItems(other))
		TriggerNotifyAndEffects(other);
};

void() trigger_restore_equip =
{
	InitOfNTrigger(trigger_restore_equip_touch);
};

// Spawnflags: 1 NO_BUILDS 2 NO_MONSTERS

void() trigger_special_zone =
{

};

//===================================================================================
// Connects to a server on touch, thanks to Agent for the idea...

void() gotoserver_touch =
{
    if (!EntCanTrigger(other,#FALSE,#TRUE,#TRUE)) return;

	if (other.classname != "player")
        return;
    if (self.event == "")
        return;
	if (self.enemy == other && self.pain_finished > time) // STAL: was sent every frame
		return;

	if (!DoTFGoalWorkForTrigger())
		return;

	self.enemy = other;
	self.pain_finished = time + 5;

	TriggerNotifyAndEffects2(other,#TRUE);
	activator = other;
	SUB_UseTargets();

    // Let's send him/her to the ip
    stuffcmd2(other,"connect ");
    stuffcmd2(other,self.event);
    stuffcmd2(other,"\n");
};

void() trigger_gotoserver =
{
    if (CheckExistence() == #FALSE) {dremove(self); return;}
	
	InitOfNTrigger(gotoserver_touch);
	
	if (self.event == "")
	{
		RPrint("Map bug: Empty server address on the spawn function of a trigger_gotoserver!\n");
		dremove(self);		
	}
};

//===================================================================================
// Simple trigger that broadcasts a global sound for all connected clients

void(string thesound, float vol, float teamno, float spectoo) BroadcastSoundTeam = 
{
	// If no team broadcast to everyone
	if (teamno == 0)
	{
		BroadcastSoundEx(thesound,vol);
		return;
	}

	local entity te;

    te = find(world, classname, "player");
	while (te != world)
    {
        if (te.is_connected && (te.team_no == teamno || Teammate2(te, teamno))) // STAL backport: Neo Mode without a Neo has no teammates
            PlayClientSoundEx(te,thesound,vol);
        
        te = find(te, classname, "player");
    }    

	if (!spectoo)
		return;

	te = find(world, classname, "spec");
	while (te != world)
    {
        if (te.is_connected)
            PlayClientSoundEx(te,thesound,vol);
        
        te = find(te, classname, "spec");
    }    
};

void() trigger_broadcast_sound_touch =
{
	if (!EntCanTrigger(other,#FALSE,#FALSE,#FALSE)) return;

	// If not enough time has passed since last
	if (self.pain_finished > time)
		return;
	
	//if (other.classname != "player")
      //  return;
    if (self.noise == "")
        return;

	if (!DoTFGoalWorkForTrigger())
		return;

	if (self.spawnflags & #SPAWNFLAG_ONLYONE)
		TriggerNotifyAndEffects2(other,#TRUE); // TRUE because we want sample to be sent to one client
	else
		TriggerNotifyAndEffects2(other,#FALSE); // FALSE because we are not sending sound to just 1 client!
	
	activator = other;
	SUB_UseTargets();

	// Play the sample to everyone!
	if (!(self.spawnflags & #SPAWNFLAG_ONLYONE))
		//BroadcastSoundEx(self.noise,self.volume);
		BroadcastSoundTeam(self.noise,self.volume, self.undercover_team, self.spawnflags & #SPAWNFLAG_SPECTOO);// self.team_no, self.spawnflags & #SPAWNFLAG_SPECTOO); CHANGED IN APRIL 2023

	self.pain_finished = time + self.attack_finished;
};

void() trigger_broadcast_sound =
{
	if (CheckExistence() == #FALSE) {dremove(self); return;}
	
	InitOfNTrigger(trigger_broadcast_sound_touch);

	if (!self.attack_finished)
		self.attack_finished = 3; // Defaulting to 3 seconds

	if (self.noise == "")
	{
		RPrint("Map bug: trigger_broadcast_sound entity without sample set!\n");
		dremove(self);
	}
};

//===================================================================================
// Entity that, when targetted will switch between touchable states of the target trigger

void() func_switch_trigger_use =
{
	if (self.target == "")
		return;

	local entity te;

	te = find(world, targetname, self.target);

	while (te)
	{
		if (te.solid == #SOLID_TRIGGER)
			te.solid = #SOLID_NOT;
		else
		{
			te.solid = #SOLID_TRIGGER;
			linkedict(te, #FALSE);
		}

		te = find(te, targetname, self.target);
	}
};

void() func_switch_trigger =
{
	self.use = func_switch_trigger_use;
};
