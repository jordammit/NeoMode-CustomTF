
/*=======================================================//
// haxxx.QC - CustomTF 3.2.OfN			   - 30/1/2001 - //
// Idea and base code by SB-1 tech, rewritten by often	 //
//=======================================================//
// Hacker related stuff 								 //
//=======================================================*/

// Haxxxoring tweaks and settings

#define HAX_MINDIST           60 // This or below will be 100% quality of connection and the few delay times
#define HAX_MAXDIST          450 // Greater than this hack will be unavailable
#define HAX_MAXFACTOR_DIST     3 // Maximum factor than can be multiplied to original delay for any hack 
#define HAX_MAXDIST_MARGIN    50 // Added to maximum dist to become the real max distance at which hack is impossible

#define MAXALIVE_BINARY_SPRITE 5 // Maximum seconds for the binary sprite to travel through

//------------------------//
// FRIENDLY HACKING TIMES
//------------------------//

// Hack repair time
#define FHAX_REPAIR         10 // STAL: CuTF 09's setting, 8 in modern Prozac

// ICE implement level times
#define FHAX_ICE1          20
#define FHAX_ICE2          25
#define FHAX_ICE3          30

// Dispenser times
#define FHAX_DISPENSER_1   15
#define FHAX_DISPENSER_2   10
#define FHAX_DISPENSER_3   30

// Sentry gun times
#define FHAX_SENTRY_1      10
#define FHAX_SENTRY_2      25
#define FHAX_SENTRY_3      30

// April 2021 - Mini turret times
#define FHAX_MINIT_1       10
#define FHAX_MINIT_2       25
#define FHAX_MINIT_3       30

// Tesla times
#define FHAX_TESLA_1       10
#define FHAX_TESLA_2       25
#define FHAX_TESLA_3       30

// Security camera times
#define FHAX_CAMERA_1      20
#define FHAX_CAMERA_2      20

// Motion sensor times
#define FHAX_SENSOR_1      20
#define FHAX_SENSOR_2      10
#define FHAX_SENSOR_3      25
#define FHAX_SENSOR_4      25 // Thief revealer

// Teleporter times
#define FHAX_TELEPORTER_1   5
#define FHAX_TELEPORTER_2  20
#define FHAX_TELEPORTER_3  30

// Field generator times
#define FHAX_FIELDGEN_1    10
#define FHAX_FIELDGEN_2    15
#define FHAX_FIELDGEN_3    20

// MegaTF turret times // march 2022
#define FHAX_TURRET_1      10
#define FHAX_TURRET_2      25
#define FHAX_TURRET_3      30

//---------------------//
// ENEMY HACKING TIMES
//---------------------//

// Dispenser times
#define EHAX_DISPENSER_1    3
#define EHAX_DISPENSER_2    6
#define EHAX_DISPENSER_3    3
#define EHAX_DISPENSER_4    4

// Sentry times
#define EHAX_SENTRY_1       3
#define EHAX_SENTRY_2       5
#define EHAX_SENTRY_3       4
#define EHAX_SENTRY_4      12

// Tesla times
#define EHAX_TESLA_1        8
#define EHAX_TESLA_2        6
#define EHAX_TESLA_3        7
#define EHAX_TESLA_4       15

// April 2021 - Miniturret times
#define EHAX_MINIT_1       10
#define EHAX_MINIT_2        8
#define EHAX_MINIT_3        9
#define EHAX_MINIT_4       12

// Camera times
#define EHAX_CAMERA_1       5
#define EHAX_CAMERA_2       2 // STAL: CuTF 09's setting, 3 in modern Prozac
#define EHAX_CAMERA_3       6
#define EHAX_CAMERA_4       5

// Motion sensor times
#define EHAX_SENSOR_1       5
#define EHAX_SENSOR_2       5
#define EHAX_SENSOR_3       5
#define EHAX_SENSOR_4       5

// Teleporter times
#define EHAX_TELEPORTER_1   3
#define EHAX_TELEPORTER_2   7
#define EHAX_TELEPORTER_3   5
#define EHAX_TELEPORTER_4   2

// Field generator times
#define EHAX_FIELDGEN_1     3
#define EHAX_FIELDGEN_2     7
#define EHAX_FIELDGEN_3     5
#define EHAX_FIELDGEN_4     2 // STAL: CuTF 09's setting, 3 in modern Prozac

// MegaTF turret times // march 2022
#define EHAX_TURRET_1     10
#define EHAX_TURRET_2      8
#define EHAX_TURRET_3      7
#define EHAX_TURRET_4     12

//=================================================//

void(float input) InitiateInterface;
string(entity thebuilding) GetBuildingName;
//float(float input) itob;
float (entity hacked) GetICELevel;
float() CheckHaxxx;
void(entity ignore, string st, string st2, string st3, string st4, string st5, string st6) teamsprint6;
void(entity ent) MuzzleFlash;
float (entity targ, entity check) visible5;
float() Engineer_RearmSentryGun;
float() Engineer_RepairSentryGun;
float() Engineer_RepairTesla;

//===========================================================================================================
// Retrieves the multiplier/factor to be applied according to player distance from the build

float(entity player, entity tbuilding) GetDistanceFactor =
{
	local float distvec, distfactor, unavail;
	distvec = vlen(player.origin - tbuilding.origin);

	unavail = #FALSE;

	if (distvec <= #HAX_MINDIST)
		distfactor = 1;
	else if (distvec >= (#HAX_MAXDIST + #HAX_MAXDIST_MARGIN))
	{
		unavail = #TRUE;
		distfactor = #HAX_MAXFACTOR_DIST;
	}
	else
	{
		local float frange, ffactor;
		frange = #HAX_MAXDIST - #HAX_MINDIST;
		ffactor = ((distvec - #HAX_MINDIST) /frange);
		
		distfactor = 1+(ffactor*(#HAX_MAXFACTOR_DIST - 1));

		if (distfactor > #HAX_MAXFACTOR_DIST)
			distfactor = #HAX_MAXFACTOR_DIST;
	}

	if (unavail)
		return -1;
	else
		return distfactor;
};

//===============================================================================
// Returns a formatted string corresponding to the hack connection quality

string(entity player, entity tbuilding) GetConnectionQuality =
{
	local float distvec, distfactor, unavail;
	local string tempstr, tempstr2;

	unavail = #FALSE;
	
	distvec = vlen(player.origin - tbuilding.origin);

	if (distvec <= #HAX_MINDIST)
		distfactor = 0;
	else if (distvec >= (#HAX_MAXDIST))
	{
		distfactor = 1;
		unavail = #TRUE;
	}
	else
	{
		local float frange, ffactor;
		frange = #HAX_MAXDIST - #HAX_MINDIST;
		ffactor = ((distvec - #HAX_MINDIST) /frange);
		
		distfactor = ffactor;

		if (distfactor >= 0.99)// <= 0.01)
			unavail = #TRUE;
	}	
	
	tempstr = ftos(rint((1 - distfactor)*100));

	tempstr = colstr(tempstr,#COLSTR_NUMBER);
	tempstr = strcat(tempstr,"•");

	if (unavail)
		tempstr = "very poor!";

	tempstr2 = strcat("\n\nSignal strength is ",tempstr);
	
	if (!distfactor)
	{
		tempstr2 = "\n\nOptimal stream connection";
		if (player.#cprint_fx & 1)
			tempstr2 = colstr(tempstr2,#COLSTR_MIX1);
		else
			tempstr2 = colstr(tempstr2,#COLSTR_MIX2);

	}
	else if (player.#cprint_fx & 1)
		tempstr2 = colstr(tempstr2,#COLSTR_RED);
	
	player.#cprint_fx = player.#cprint_fx + 1;	
	
	return tempstr2;
};

//========================================================================================================
// Construct menu item string for display

string(float numitem, string menustr, float mintime, float factordist) ConstructHackMenuItem =
{
	local string strres, tmpstr;
	
	tmpstr = ftos(numitem);
	tmpstr = colstr(tmpstr,#COLSTR_NUMBER);

	strres = strcat("\n",tmpstr);
	
	strres = strcat(strres,".. ");

	strres = strcat(strres,menustr);

	if (factordist == -1)
	{
		strres = strcat(strres,"        ");
	}
	else
	{
		tmpstr = ftos(rint(mintime*factordist)); // was floor()
		if (strlen(tmpstr) < 2)
			strres = strcat(strres," ");
			//tmpstr = strcat(" ",tmpstr);	// old code - was outputting [ x sec]
			
		tmpstr = colstr(tmpstr,#COLSTR_NUMBERV);

		strres = strcat(strres,"€");
		
		strres = strcat(strres,tmpstr);
		strres = strcat(strres," sec›");
	}

	return strres;
};

void () Menu_Friend_Hax =
{
	local entity demontwo;
	demontwo = self.hack_target; // STAL backport: CyberNet's .hack_target, no GetDemonTwo
	
	if (demontwo == world) // safety
    {
        sprint(self,#PRINT_HIGH,"You have lost the connection!\n");
        ResetMenu();
        return;
    }
	
	local string temporal;
	local float distancefactor;
	distancefactor = GetDistanceFactor(self, demontwo);
	if (skillset_neo) // STAL: neo mode halfs hack time, shown here too
	if (distancefactor != -1)
		distancefactor = distancefactor * 0.5;

    local string st,st2,st3,st4,st5,st6,st7;

    st6="\n\nCom≠Link ÂÛÙ·‚ÏÈÛËÂ‰";

	temporal = GetConnectionQuality(self,demontwo);
	st6 = strcat(st6,temporal);

	if (distancefactor == -1)
		st6="\n\nConnection beyond reach!";

    st7=" ¡„ÙÈÔÓ:                    \n\n";
    //st5="\n\n.. Hack-Repair       €8 sec›\n\n.. ŒÔÙËÈÓÁ                  "; 
	
	//if (!visible2x(self,demontwo)) {st6="\n\nLost connection with target!\n"; distancefactor = -1;} // Added the distancefactor assignment and moved code up here
	if (!visible5(self,demontwo)) {st6="\n\nLost connection with target!\n"; distancefactor = -1;} // Added the distancefactor assignment and moved code up here

	temporal = ConstructHackMenuItem(8,"Hack-Repair      ",#FHAX_REPAIR,distancefactor);

	st5 = strcat ("\n",temporal);
    st5 = strcat(st5,"\n\n.. ŒÔÙËÈÓÁ                  ");

	st4="";
    
	//st2="\n.. Add ÏÂˆÂÏ  ICE  €20 sec›";
	st2 = ConstructHackMenuItem(2,"Add ÏÂˆÂÏ  ICE  ",#FHAX_ICE1,distancefactor);

    //if (!visible2x(self,demontwo)) {st6="\n\nLost connection with target!\n"; distancefactor = -1;}
/*    else 
    {
        local float dist;
        dist = vlen(self.origin - demontwo.origin);
        if (dist > #HAX_UNSTABLEDIST)
        {
            st6="\n\nUnstable connection with target!\n";
        }
    }*/

    if (Teammate(demontwo.real_owner, self))
	{
		if (demontwo.classname == "building_dispenser")
        {
            st7="Target∫ Friendly Dispenser\n";  // October 2020 removed a newline
            //st=".. Improve capacity €15 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_DISPENSER_1,distancefactor);
            //st3="\n.. Enhance armour   €10 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_DISPENSER_2,distancefactor);
            //st4="\n.. Upgrade          €30 sec›";
			st4 = ConstructHackMenuItem(4,"Upgrade          ",#FHAX_DISPENSER_3,distancefactor);
        }
		else if (demontwo.classname == "building_sentrygun")
        {
            st7="Target∫ Friendly Sentry Gun\n";			
            //st=".. Improve capacity €10 sec›"; // DONE - increase shells only
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_SENTRY_1,distancefactor);
            //st3="\n.. Enhance armour   €25 sec›";
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_SENTRY_2,distancefactor);
            //st4="\n.. Enhance circuits €30 sec›"; // DONE
			st4 = ConstructHackMenuItem(4,"Enhance circuits ",#FHAX_SENTRY_3,distancefactor);
		}
        else if (demontwo.classname == "building_tesla")
        {
            st7="Target∫ Friendly Tesla Sentry\n";
            // st=".. Improve capacity €10 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_TESLA_1,distancefactor);
            //st3="\n.. Enhance armour   €25 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_TESLA_2,distancefactor);
            //st4="\n.. Enhance circuits €30 sec›"; //\n.. Add TractorBeam €20 sec›");
			st4 = ConstructHackMenuItem(4,"Enhance circuits ",#FHAX_TESLA_3,distancefactor);
		}
		else if (demontwo.classname == "building_miniturret")
        {
            st7="Target∫ Friendly Mini-Turret\n";
            // st=".. Improve capacity €10 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_MINIT_1,distancefactor);
            //st3="\n.. Enhance armour   €25 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_MINIT_2,distancefactor);
            //st4="\n.. Enhance circuits €30 sec›"; //\n.. Add TractorBeam €20 sec›");
			st4 = ConstructHackMenuItem(4,"Enhance circuits ",#FHAX_MINIT_3,distancefactor);
		}
        else if (demontwo.classname == "building_camera")
        {
            st7="Target∫ Friendly Camera\n";
            //st=".. Improve sensors  €20 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve sensors  ",#FHAX_CAMERA_1,distancefactor);
            //st3="\n.. Enhance armour   €20 sec›"; // DONE       
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_CAMERA_2,distancefactor);
		}
        else if (demontwo.classname == "building_sensor")
        {
            st7="Target∫ Friendly Motion Sensor\n";
            //st=".. Improve range    €20 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve range    ",#FHAX_SENSOR_1,distancefactor);
            //st3="\n.. Enhance armour   €10 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_SENSOR_2,distancefactor);
            //st4="\n.. Add spy revealer €25 sec›"; // DONE
			st4 = ConstructHackMenuItem(4,"Add spy revealer ",#FHAX_SENSOR_3,distancefactor);
        }
        else if (demontwo.classname == "building_teleporter")
        {
            st7="Target∫ Friendly Teleporter\n";
            //st=".. Improve capacity  €5 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_TELEPORTER_1,distancefactor);
            //st3="\n.. Enhance armour   €20 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_TELEPORTER_2,distancefactor);
            //st4="\n.. Increase range   €30 sec›"; // DONE
			st4 = ConstructHackMenuItem(4,"Increase range   ",#FHAX_TELEPORTER_3,distancefactor);
        }
        else if (demontwo.classname == "building_fieldgen")
        {
            st7="Target∫ Friendly Field Generator\n";
            //st=  ".. Improve capacity €10 sec›"; // DONE
			st = ConstructHackMenuItem(1,"Improve capacity ",#FHAX_FIELDGEN_1,distancefactor);
            //st3="\n.. Enhance armour   €15 sec›"; // DONE
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_FIELDGEN_2,distancefactor);
            //st4="\n.. Increase range   €20 sec›"; // DONE
			st4 = ConstructHackMenuItem(4,"Increase range   ",#FHAX_FIELDGEN_3,distancefactor);
        }
		// March 2022
		else if (demontwo.classname == "monster_turret")
		{
			st7="Target∫ Friendly Base-Turret\n";
			st = ConstructHackMenuItem(1,"Increase range   ",#FHAX_TURRET_1,distancefactor);
			st3 = ConstructHackMenuItem(3,"Enhance armour   ",#FHAX_TURRET_2,distancefactor);
			st4 = ConstructHackMenuItem(4,"Enhance circuits ",#FHAX_TURRET_3,distancefactor);
		}
    }

    if (demontwo.all_active & #IMPROVED_ONE)
    {
        st="\n"; // October 2020 added newline, was empty string
    }
    if (demontwo.all_active & #IMPROVED_TWO)
    {
        //st2="\n.. Add ÏÂˆÂÏ  ICE  €25 sec›";
		st2 = ConstructHackMenuItem(2,"Add ÏÂˆÂÏ  ICE  ",#FHAX_ICE2,distancefactor);
        if (demontwo.all_active & #IMPROVED_FIVE)
        {
            //st2="\n.. Add ÏÂˆÂÏ  ICE  €30 sec›";
			st2 = ConstructHackMenuItem(2,"Add ÏÂˆÂÏ  ICE  ",#FHAX_ICE3,distancefactor);

            if (demontwo.all_active & #IMPROVED_SIX)
               st2="\n";
        }        
    }
    if (demontwo.all_active & #IMPROVED_THREE)
    {
        st3="\n";
    }
    
    if (demontwo.classname != "building_sensor")
    {
        if (demontwo.all_active & #IMPROVED_FOUR)
        {
			st4="\n";
        }
    }
    else
    {
        if (demontwo.all_active & #IMPROVED_FOUR)
        {
            if (demontwo.all_active & #IMPROVED_SEVEN)
                st4="\n";
            else
                //st4="\n.. Thief revealer   €25 sec›";
				st4 = ConstructHackMenuItem(4,"Thief revealer   ",#FHAX_SENSOR_4,distancefactor);
        }
    }

	st7 = strcat("\n\n",st7); // Add white space at top - October 2020

	// April 2021 - Add target owner
	st7 = strcat(st7,"\nDevice owner∫ ");
	st7 = strcat(st7,demontwo.real_owner.netname);
	st7 = strcat(st7,"\n");

    CenterPrint7(self,st7,st,st2,st3,st4,st5,st6);
};

void(float inp) Menu_FriendHax_Inp =
{
	if (self.classname != "player" || self.hack_target == world)
		return;
	
	if (inp == 10)
	{
		self.impulse=0;
		self.hack_target=world;
		BackFlash(self,1);
		sprint(self,#PRINT_LOW,"Leaving connection with device..\n");
		//CuTFMenuSound(#MENUSOUND_SELL);
		ResetMenu();
		return;
	}
	if (inp == 8)
	{
		self.impulse=0;
		InitiateInterface(inp);
		ResetMenu();
		return;
	}
	if (inp < 5 && inp > 0)
	{
		
		if (inp == 4)
		{
			if (self.hack_target.classname == "building_sensor")
			{
				if (self.hack_target.all_active & #IMPROVED_FOUR)
					inp = 7; // already has spy revealer so go for thief, check if it already has thief revealer below..
			}
			else if (self.hack_target.classname == "building_camera")
				return; // CAMERAS doenst have a 4th frienly hack
		}
		if (inp == 2 && self.hack_target.all_active & #IMPROVED_SIX)
			return; // device completelly iced, so do nothing
		
		if (self.hack_target.all_active & itob(inp) && inp != 2) // exclude ICE's
			return; // device already has this hack done, so do nothing

		InitiateInterface(inp);
		ResetMenu();		
		self.impulse = 0;
	}

};

void(float inp) Menu_EnemyHax_Inp =
{
	if (self.classname != "player" || self.hack_target == world)
		return;
	
	if (inp == 10)
	{
		self.impulse=0;
		self.hack_target=world;
		BackFlash(self,1);
		sprint(self,#PRINT_LOW,"Leaving connection with device..\n");
		//CuTFMenuSound(#MENUSOUND_SELL);
		ResetMenu();
		return;
	}
	if (inp < 5 && inp > 0)
	{
		if (self.hack_target.is_malfunctioning & itob(inp))
			return;
		
		InitiateInterface(inp);
		ResetMenu();		
		self.impulse = 0;
	}

};

void () Menu_Enemy_Hax =
{
	local entity demontwo;
	demontwo = self.hack_target; // STAL backport: CyberNet's .hack_target, no GetDemonTwo
	
	if (demontwo == world) // safety
    {
        sprint(self,#PRINT_HIGH,"You have lost the connection!\n");
        ResetMenu();
        return;
    }

    local string st,st2,st3,st4,st5,st6,st7;

	local string temporal;
	local float distancefactor;
	distancefactor = GetDistanceFactor(self, demontwo);
	if (skillset_neo) // STAL: neo mode halfs hack time, shown here too
	if (distancefactor != -1)
		distancefactor = distancefactor * 0.5;

    st6="\n\nCom≠Link ÂÛÙ·‚ÏÈÛËÂ‰";

	temporal = GetConnectionQuality(self,demontwo);
	st6 = strcat(st6,temporal);

	if (distancefactor == -1)
		st6="\n\nConnection beyond reach!";

    st5="\n\n.. ŒÔÙËÈÓÁ                  ";
    st7=" ¡„ÙÈÔÓ:                    \n\n";

    //if (!visible2x(self,demontwo)) {st6="\n\nLost connection with target!\n"; distancefactor = -1;}
    if (!visible5(self,demontwo)) {st6="\n\nLost connection with target!\n"; distancefactor = -1;}
    /*else 
    {
        local float dist;
        dist = vlen(self.origin - demontwo.origin);
        if (dist > #HAX_UNSTABLEDIST)
        {
            st6="\n\nUnstable connection with target!\n";
        }
    }*/

    if (!Teammate(demontwo.real_owner, self))
	{
		if (demontwo.classname == "building_dispenser")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Dispenser\n";
            //st=".. Disable           €3 sec›";
			st = ConstructHackMenuItem(1,"Disable          ",#EHAX_DISPENSER_1,distancefactor);
            //st2="\n.. Booby trap        €6 sec›";
			st2 = ConstructHackMenuItem(2,"Booby trap       ",#EHAX_DISPENSER_2,distancefactor);
            //st3="\n.. No production     €3 sec›";
			st3 = ConstructHackMenuItem(3,"No production    ",#EHAX_DISPENSER_3,distancefactor);
            //st4="\n.. Subtle bomb       €4 sec›";        
			st4 = ConstructHackMenuItem(4,"Subtle bomb      ",#EHAX_DISPENSER_4,distancefactor);
        }
		else if (demontwo.classname == "building_sentrygun")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Sentry Gun\n";
			//st=".. Incapacitate      €3 sec›";
			st = ConstructHackMenuItem(1,"Incapacitate     ",#EHAX_SENTRY_1,distancefactor);
            //st2="\n.. Reduce accuracy   €5 sec›";
			st2 = ConstructHackMenuItem(2,"Reduce accuracy  ",#EHAX_SENTRY_2,distancefactor);
            //st3="\n.. RL malfunction    €4 sec›";
			st3 = ConstructHackMenuItem(3,"RL malnfunction  ",#EHAX_SENTRY_3,distancefactor);
            //st4="\n.. Hostile takeover €12 sec›";            
			st4 = ConstructHackMenuItem(4,"Hostile takeover ",#EHAX_SENTRY_4,distancefactor); 
        }
		else if (demontwo.classname == "building_tesla")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Tesla Sentry\n";            
            //st=".. Incapacitate      €8 sec›";
            st = ConstructHackMenuItem(1,"Incapacitate     ",#EHAX_TESLA_1,distancefactor);
			//st2="\n.. Reduce output     €6 sec›";
			st2 = ConstructHackMenuItem(2,"Reduce ouput     ",#EHAX_TESLA_2,distancefactor);
            //st3="\n.. Overload          €7 sec›";
			st3 = ConstructHackMenuItem(3,"Overload         ",#EHAX_TESLA_3,distancefactor);
            //st4="\n.. Hostile takeover €15 sec›";
			st4 = ConstructHackMenuItem(4,"Hostile takeover ",#EHAX_TESLA_4,distancefactor);
		}
		else if (demontwo.classname == "building_miniturret")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Mini-Turret\n";            
            //st=".. Incapacitate      €8 sec›";
            st = ConstructHackMenuItem(1,"Incapacitate gun ",#EHAX_MINIT_1,distancefactor);
			//st2="\n.. Reduce output     €6 sec›";
			st2 = ConstructHackMenuItem(2,"Efficiency flaw  ",#EHAX_MINIT_2,distancefactor);
            //st3="\n.. Overload          €7 sec›";
			st3 = ConstructHackMenuItem(3,"Overload cannon  ",#EHAX_MINIT_3,distancefactor);
            //st4="\n.. Hostile takeover €15 sec›";
			st4 = ConstructHackMenuItem(4,"Hostile takeover ",#EHAX_MINIT_4,distancefactor);
		}
        else if (demontwo.classname == "building_camera")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Camera\n";
            //st=".. Disable comms     €5 sec›";
			st = ConstructHackMenuItem(1,"Disable comms    ",#EHAX_CAMERA_1,distancefactor);
            //st2="\n.. Disable speaker   €2 sec›";
			st2 = ConstructHackMenuItem(2,"Disable speaker  ",#EHAX_CAMERA_2,distancefactor);
            //st3="\n.. Sensor ghosts     €6 sec›";
			st3 = ConstructHackMenuItem(3,"Sensor ghosts    ",#EHAX_CAMERA_3,distancefactor);
            //st4="\n.. Hostile takeover  €5 sec›";
			st4 = ConstructHackMenuItem(4,"Assassin lens    ",#EHAX_CAMERA_4,distancefactor);
   		}
        else if (demontwo.classname == "building_sensor")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Motion Sensor\n";
            //st=".. Disable sound     €5 sec›";
			st = ConstructHackMenuItem(1,"Disable sound    ",#EHAX_SENSOR_1,distancefactor);
            //st2="\n.. Disable light     €5 sec›";
			st2 = ConstructHackMenuItem(2,"Disable light    ",#EHAX_SENSOR_2,distancefactor);
            //st3="\n.. Deactivate        €5 sec›";
			st3 = ConstructHackMenuItem(3,"Deactivate       ",#EHAX_SENSOR_3,distancefactor);
            //st4="\n.. Hostile takeover  €5 sec›";
			st4 = ConstructHackMenuItem(4,"Hostile takeover ",#EHAX_SENSOR_4,distancefactor);
        }
        else if (demontwo.classname == "building_teleporter")
		{
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Teleporter\n";
            //st=".. Item stripper     €3 sec›";
			st = ConstructHackMenuItem(1,"Item stripper    ",#EHAX_TELEPORTER_1,distancefactor);
            //st2="\n.. Void location     €7 sec›";
			st2 = ConstructHackMenuItem(2,"Void location    ",#EHAX_TELEPORTER_2,distancefactor);
            //st3="\n.. Target builder    €5 sec›";
			st3 = ConstructHackMenuItem(3,"Target builder   ",#EHAX_TELEPORTER_3,distancefactor);
            //st4="\n.. Disable           €2 sec›";
			st4 = ConstructHackMenuItem(4,"Disable          ",#EHAX_TELEPORTER_4,distancefactor);
        }
        else if (demontwo.classname == "building_fieldgen")
		{
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Field Generator\n";
            //st=".. Corrupt Generator €3 sec›";
			st = ConstructHackMenuItem(1,"Corrupt signal   ",#EHAX_FIELDGEN_1,distancefactor);
            //st2="\n.. Engineer Trap     €7 sec›";
			st2 = ConstructHackMenuItem(2,"Engineer trap    ",#EHAX_FIELDGEN_2,distancefactor);
            //st3="\n.. Reduce Output     €5 sec›";
			st3 = ConstructHackMenuItem(3,"Reduce output    ",#EHAX_FIELDGEN_3,distancefactor);
            //st4="\n.. Disable           €2 sec›";
			st4 = ConstructHackMenuItem(4,"Disable          ",#EHAX_FIELDGEN_4,distancefactor);
        }
		// March 2022
		else if (demontwo.classname == "monster_turret")
        {
            st7="‘·ÚÁÂÙ: ≈ÓÂÌ˘ Base-Turret\n";            
            //st=".. Incapacitate      €8 sec›";
            st = ConstructHackMenuItem(1,"Incapacitate gun ",#EHAX_TURRET_1,distancefactor);
			//st2="\n.. Reduce output     €6 sec›";
			st2 = ConstructHackMenuItem(2,"Efficiency flaw  ",#EHAX_TURRET_2,distancefactor);
            //st3="\n.. Overload          €7 sec›";
			st3 = ConstructHackMenuItem(3,"Overload cannons ",#EHAX_TURRET_3,distancefactor);
            //st4="\n.. Hostile takeover €15 sec›";
			st4 = ConstructHackMenuItem(4,"Hostile takeover ",#EHAX_TURRET_4,distancefactor);
		}
	}

    if (demontwo.is_malfunctioning & #SCREWUP_ONE)
    {
        st="\n"; // added newline October 2020
    }
    if (demontwo.is_malfunctioning & #SCREWUP_TWO)
    {
        st2="\n";
    }
    if (demontwo.is_malfunctioning & #SCREWUP_THREE)
    {
        st3="\n";
    }
    if (demontwo.is_malfunctioning & #SCREWUP_FOUR)
    {
        st4="\n";
    }

	st7 = strcat("\n\n",st7); // Added whitespace at the top - October 2020

	// April 2021 - Add target owner
	st7 = strcat(st7,"\nDevice owner∫ ");
	st7 = strcat(st7,demontwo.real_owner.netname);
	st7 = strcat(st7,"\n");

    CenterPrint7(self,st7,st,st2,st3,st4,st5,st6);   
};

/*
===============
SBFireInterface

Uses the Cyber Interface on whatever you're looking at.

OfN - Rewritten
===============
*/

void() SBFireInterface =
{
	if (CheckHaxxx() == #FALSE) return;
	
	local entity oself;
	local entity targ;
	local float hackThis;
	local float healed;
	local string st;

	targ = self.martyr_enemy;
	hackThis = self.has_camera;   
	
	oself = self;
	
	self = self.owner;
	
	oself.think = SUB_Remove;	
	oself.nextthink = 0.1;
	dremove(oself);
	
	self.is_haxxxoring = 0;

	self.tfstate = self.tfstate - (self.tfstate & #TFSTATE_CANT_MOVE);
	TeamFortress_SetSpeed(self);

	if (hackThis == -2)
	{
		sprint(self, #PRINT_HIGH, "Hack aborted.\n");
		return;
	}

	if (targ.classname == "player" && (targ.cutf_items & #CUTF_CYBERAUG))
	{
		if (!Teammate(targ, self))
		{
			targ.is_malfunctioning = 1;
			sprint(targ, #PRINT_HIGH, "Oh no! Your cybernetic augmentations are malfunctioning!\n");
			sprint(self, #PRINT_HIGH, "You tamper with ", targ.netname, "'s cybernetic augmentations.\n");
		}
		else if (Teammate(targ, self) && targ.is_malfunctioning)
		{
			targ.is_malfunctioning = 0;
			sprint(targ, #PRINT_HIGH, self.netname, " adjusts your cybernetics to work properly again.\n");
			sprint(self, #PRINT_HIGH, "You readjust ", targ.netname, "'s CyberAugs to work properly again.\n");
		}
	}
	else if (IsBuilding(targ) || targ.classname == "monster_turret")
	{
		if (!Teammate(targ.real_owner, self) && GetICELevel(targ)==1 && FavorBadRoll(self, world, 0.2)) // Favor adjusts it
		{
			sprint(self, #PRINT_HIGH, "This device has a ");
			StartEffectColorText(self,#PRINT_HIGH,0);
			sprint(self, #PRINT_HIGH,"level 1 ICE");
			EndColoredText(self,#PRINT_HIGH);
			sprint(self, #PRINT_HIGH,", it's not easy to hack!\n");
			//sprint(targ.real_owner, #PRINT_HIGH,"Somebody tried to hack your stuff...\n");
			return;
		}
		if (!Teammate(targ.real_owner, self) && GetICELevel(targ)==2)
		{
			sprint(self, #PRINT_HIGH, "This device is ");
			StartEffectColorText(self,#PRINT_HIGH,0);
			sprint(self, #PRINT_HIGH,"hack-protected");
			EndColoredText(self,#PRINT_HIGH);
			sprint(self, #PRINT_HIGH,".\n");
			
			if (targ.classname != "monster_turret") // March 2022
				sprint(targ.real_owner, #PRINT_HIGH,"Somebody just tried to hack your stuff...\n");
			else // March 2022
			{
				st = MTF_GetKindTurretDesc(targ);
				teamprefixsprint(targ.team_no,world);
				teamsprint7(targ.team_no,"An enemy just tried to hack our ",st," base-turret\n","","","","");
			}
			return;
		}
		if (!Teammate(targ.real_owner, self) && GetICELevel(targ)==3)
		{
			sprint(self, #PRINT_HIGH, "This device is hack-protected with a ");
			StartEffectColorText(self,#PRINT_HIGH,0);
			sprint(self, #PRINT_HIGH, "level 3 ICE");
			EndColoredText(self,#PRINT_HIGH);
			sprint(self, #PRINT_HIGH, "!\n");
			deathmsg=#DMSG_ANTIHACK;
			TF_T_Damage(self, self, targ, self.health + 50, #TF_TD_DIRECT | #TF_TD_IGNOREARMOUR | #TF_TD_IGNORERESIST | #TF_TD_FORCEDEATH | #TF_TD_NO_INVUL, #TF_TD_OTHER); // STAL backport: modern Prozac's flags
			
			sound (self, #CHAN_MISC, "effects/crunch.wav", 1, #ATTN_NONE);

			return;
		}
		
		MuzzleFlash(targ);
		sound(targ,#CHAN_MISC,"weapons/cambeep.wav",1, #ATTN_NORM);

		BackFlash(self,1);
		
		if (!Teammate(targ.real_owner, self))
		{
			sprint(self, #PRINT_HIGH, "You make a few adjustments...\n");
			if (hackThis == #SCREWUP_ONE)
			{
				targ.is_malfunctioning = targ.is_malfunctioning | #SCREWUP_ONE;
				if (targ.classname == "building_sentrygun") // 
					sprint(self, #PRINT_HIGH, "The sentrygun is now incapacitated.\n");
				else if (targ.classname == "building_tesla")
					sprint(self, #PRINT_HIGH, "The tesla won't shoot any more.\n");
				else if (targ.classname == "building_miniturret")
					sprint(self, #PRINT_HIGH, "The mini-turret targeting system is broken now.\n");
				else if (targ.classname == "building_sensor")
					sprint(self, #PRINT_HIGH, "Better when it doesn't make so much noise.\n");
				else if (targ.classname == "building_dispenser")
					sprint(self, #PRINT_HIGH, "This is one dispenser that won't dispense any more.\n");
				else if (targ.classname == "building_camera")
					sprint(self, #PRINT_HIGH, "The camera won't be reporting to its owner any longer, but to all outward appearances remains the same.\n");
				else if (targ.classname == "building_teleporter")
					sprint(self, #PRINT_HIGH, "The teleporter will now strip the items off all who enter...\n");
				else if (targ.classname == "building_fieldgen")
					sprint(self, #PRINT_HIGH, "The field generator is now rigged to hurt teammates...\n");
				// March 2022
				else if (targ.classname == "monster_turret")
					sprint(self, #PRINT_HIGH, "This base turret cannons are now incapacitated.\n");
			}
			else if (hackThis == #SCREWUP_TWO)
			{
				targ.is_malfunctioning = targ.is_malfunctioning | #SCREWUP_TWO;
				if (targ.classname == "building_sentrygun")
					sprint(self, #PRINT_HIGH, "The sentrygun's accuracy is now reduced.\n");
				else if (targ.classname == "building_tesla")
					sprint(self, #PRINT_HIGH, "This tesla won't put out enough amperage to hurt a fly.\n");
				else if (targ.classname == "building_miniturret")
					sprint(self, #PRINT_HIGH, "The cannon of the mini-turret is flawed now.\n");
				else if (targ.classname == "building_camera")
					sprint(self, #PRINT_HIGH, "The camera is silenced.\n");
				else if (targ.classname == "building_sensor")
					sprint(self, #PRINT_HIGH, "That glow was always pretty annoying anyway.\n");
				else if (targ.classname == "building_dispenser")
				{
					sprint(self, #PRINT_HIGH, "The dispenser is now rigged to explode!\n");
					targ.martyr_enemy = self;
				}
				else if (targ.classname == "building_teleporter")
				{
					sprint(self, #PRINT_HIGH, "Entering this teleporter could be unhealthy...\n");
					targ.martyr_enemy = self;
				}
				else if (targ.classname == "building_fieldgen")
				{
					sprint(self, #PRINT_HIGH, "Better not use a spanner on this one...\n");
					//targ.martyr_enemy = self; // FIX: used on fieldgens to point to field
				}
				// March 2022
				else if (targ.classname == "monster_turret")
					sprint(self, #PRINT_HIGH, "The aiming of this base turret is severely impaired now.\n");
			}
			else if (hackThis == #SCREWUP_THREE)
			{
				targ.is_malfunctioning = targ.is_malfunctioning | #SCREWUP_THREE;
				if (targ.classname == "building_sentrygun")
					sprint(self, #PRINT_HIGH, "The sentrygun rocket launcher will now malfunction...\n");
				else if (targ.classname == "building_tesla")
					sprint(self, #PRINT_HIGH, "The tesla may experience some technical difficulties the next time it fires...\n");
				else if (targ.classname == "building_miniturret")
					sprint(self, #PRINT_HIGH, "The mini-turret will self-destruct on firing now.\n");
				else if (targ.classname == "building_camera")
					sprint(self, #PRINT_HIGH, "This camera will be reading ghosts now...\n");
				else if (targ.classname == "building_dispenser")
					sprint(self, #PRINT_HIGH, "The dispenser will no longer regenerate ammo.\n");
				else if (targ.classname == "building_teleporter")
					sprint(self, #PRINT_HIGH, "The teleporter will now teleport directly to its builder!\n");
				else if (targ.classname == "building_sensor")
					sprint(self, #PRINT_HIGH, "The sensor is now off.\n");
				else if (targ.classname == "building_fieldgen")
					sprint(self, #PRINT_HIGH, "The field generator won't hurt too much now.\n");
				else if (targ.classname == "monster_turret") // March 2022
					sprint(self, #PRINT_HIGH, "This base-turret will explode on engaging enemy now.\n");
			}
			else if (hackThis == #SCREWUP_FOUR)
			{
				if (targ.classname == "monster_turret") // STAL backport: modern Prozac's else branch, put first
				{
					st = MTF_GetKindTurretDesc(targ);

					sprint(self, #PRINT_HIGH, "This ", st, " base-turret is now ours!\n");
					
					teamprefixsprint(self.team_no,self);
					teamsprint6(self,self.netname," hacked an enemy ", st, " base-turret, now it's ours!\n","","");

					targ.team_no = self.team_no;
				}
				else if (targ.classname != "building_dispenser" && targ.classname != "building_teleporter" && targ.classname != "building_fieldgen" && targ.classname != "building_camera")
				{
					local string st;
					st=GetBuildingName(targ);

					sprint(targ.real_owner, #PRINT_HIGH,"You've lost the control of your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH, "!!\n");

					sprint (self, #PRINT_HIGH, "The ");
					sprint (self, #PRINT_HIGH, st);
					sprint (self,#PRINT_HIGH," is now yours!\n");	

					teamprefixsprint(self.team_no,self);
					teamsprint6(self,self.netname," hacked ",targ.real_owner.netname,"'s ",st,", now it's ours!\n");

					teamprefixsprint(targ.real_owner.team_no,targ.real_owner);
					teamsprint6(targ.real_owner,targ.real_owner.netname," has lost the control of his ",st,"!\n","","");

					if (targ.classname == "building_sentrygun")
					{
						targ.real_owner.has_sentry = targ.real_owner.has_sentry - (targ.real_owner.has_sentry & targ.dont_do_triggerwork);
						targ.dont_do_triggerwork = 0;
						//self.has_sentry = #TRUE;
						targ.material = 0; // Reset sentry multifrag
						targ.frags = 0;
					}
					else if (targ.classname == "building_tesla")
					{
						targ.real_owner.has_tesla = targ.real_owner.has_tesla - (targ.real_owner.has_tesla & targ.dont_do_triggerwork);
						targ.dont_do_triggerwork = 0;

						//targ.real_owner.has_tesla = #FALSE;
						//self.has_tesla = #TRUE;
						targ.material = 0; // Reset tesla multifrag
						targ.frags = 0;
					}
					else if (targ.classname == "building_miniturret")
					{
						targ.real_owner.has_mini = targ.real_owner.has_mini - (targ.real_owner.has_mini & targ.has_sentry);
						targ.has_sentry = 0;

						targ.material = 0; // Reset miniturret multifrag
						targ.frags = 0;
					}
					/*else if (targ.classname == "building_camera")
					{
						SwitchMeFromCamera(targ.real_owner); 
						targ.real_owner.has_camera = #FALSE;
						//self.has_camera = #TRUE;
					}*/
					else if (targ.classname == "building_sensor")
					{
						targ.real_owner.has_sensor = #FALSE;
						//self.has_sensor = #TRUE;
					}

					targ.real_owner = self;
					targ.team_no = self.team_no;				
				}		 
				else if (targ.classname == "building_camera") // April 2022
				{
					sprint(self, #PRINT_HIGH, "Viewing through this camera now would be very unhealthy!\n");
					targ.is_malfunctioning = targ.is_malfunctioning | #SCREWUP_FOUR;
				}
				else if (targ.classname == "building_fieldgen")
				{
					sprint(self, #PRINT_HIGH, "The field generator is now disabled.\n");
					targ.is_malfunctioning = #SCREWUP_FOUR;
				}
				else if (targ.classname == "building_teleporter")
				{
					sprint(self, #PRINT_HIGH, "The teleporter is now broken.\n");
					targ.is_malfunctioning = #SCREWUP_FOUR;
				}
				else if (targ.classname == "building_dispenser")
				{
					sprint(self, #PRINT_HIGH, "The dispenser will explode when someone attempts to withdraw armour!\n");
					targ.martyr_enemy = self;
					targ.is_malfunctioning = #SCREWUP_FOUR;
				}
			}
			else
			{
				sprint(self, #PRINT_HIGH, "Your attempt at hacking fails.\n");
			}
		}
		else if (Teammate(targ, self) && hackThis == -1)
		{
			if (targ.is_malfunctioning)
			{
				targ.is_malfunctioning = 0;

				sprint(self, #PRINT_HIGH, "You correct the machine's malfunction.\n");
				
				local string st;
				st=GetBuildingName(targ);

				if (targ.classname == "monster_turret") // March 2022 (STAL backport: put first)
				{
					teamprefixsprint(self.team_no,self);
					teamsprint6(self,self.netname, " fixes our malfuntioning base-turret\n","","","","");
				}
				else if (self!=targ.real_owner)
				{					 
					sprint(targ.real_owner, #PRINT_HIGH, "your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH," has been fixed by ");
					sprint(targ.real_owner, #PRINT_HIGH, self.netname);
					sprint(targ.real_owner, #PRINT_HIGH, "\n");

					teamprefixsprintbi(self.team_no,self,targ.real_owner);
					teamsprintbi(self,targ.real_owner,targ.real_owner.netname,"'s malfunctioning ",st," has been fixed by ",self.netname,"\n");
				}
				else
				{
					teamprefixsprint(self.team_no,self);
					teamsprint6(self,self.netname, " fixes his malfuntioning ",st,"\n","","");
				}
			}
			else
			{
				//WK 1/15/08 Hack repair now actually repairs and recharges sentries and teslas
				if (targ.classname=="building_tesla") {
					self.building = targ;
					healed = Engineer_RepairTesla();
					if (healed > 0) 
						sprint(self, #PRINT_HIGH, "You repair and recharge the tesla.\n");
					else
						sprint(self, #PRINT_HIGH, "There is nothing wrong with this machine.\n");
				}
				else if (targ.classname=="building_sentrygun") {
					self.building = targ;
					healed = Engineer_RearmSentryGun();
					healed = healed + Engineer_RepairSentryGun();
					if (healed) 
						sprint(self, #PRINT_HIGH, "You repair and rearm the sentry gun.\n");
					else
						sprint(self, #PRINT_HIGH, "There is nothing wrong with this machine.\n");
				}
			}
		}
		else if (Teammate(targ, self))
		{
			//FRIENDLY IMPROVEMENTS
			targ.all_active = targ.all_active | hackThis;

			local string st;
			st=GetBuildingName(targ);

			sprint(self, #PRINT_HIGH, "You make a few adjustments...\n");
			
			if (hackThis == #IMPROVED_ONE)
			{
				if (targ.classname=="building_sensor")
				{
					sprint(self, #PRINT_HIGH, "The sensor has greater detection range now.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH,"your motion sensor has greater detection range thanks to ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, ".\n");
					}
				}
				else if (targ.classname=="building_camera")
				{
					sprint(self, #PRINT_HIGH, "The camera has greater range of view now.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your camera, it has better sensors now.\n");
					}

				}
				else if (targ.classname=="building_tesla") 
				{
					targ.maxammo_cells=targ.maxammo_cells*2;
					sprint(self, #PRINT_HIGH, "The tesla has extra cells capacity now.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your tesla, it has extra capacity for cells now.\n");
					}


				}
				else if (targ.classname=="building_miniturret") 
				{
					targ.maxammo_shells=targ.maxammo_shells*2;
					sprint(self, #PRINT_HIGH, "The mini-turret has extra shells capacity now.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your tesla, it has extra capacity for shells now.\n");
					}
				}
				else if (targ.classname=="building_sentrygun")
				{				 
					targ.maxammo_shells=targ.maxammo_shells*2;
					sprint(self, #PRINT_HIGH, "The sentry gun has greater ammo capacity for shells now.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your sentry gun, it has extra capacity for shells now.\n");
					}

				}
				else if (targ.classname=="building_dispenser")
				{				 
					sprint(self, #PRINT_HIGH, "The dispenser capacity was increased.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your dispenser to increase its capacity.\n");
					}

				}
				else if (targ.classname=="building_teleporter")
				{				 
					targ.maxammo_cells=targ.maxammo_cells*2;

					sprint(self, #PRINT_HIGH, "The teleporter cells capacity was increased.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your teleporter to increase its cells capacity.\n");
					}

				}
				else if (targ.classname=="building_fieldgen")
				{				 
					targ.maxammo_cells=targ.maxammo_cells*2;

					sprint(self, #PRINT_HIGH, "The field generator cells capacity was increased.\n");
					
					if (self != targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH," hacked your field generator to increase its cells capacity.\n");
					}

				}
				else if (targ.classname=="monster_turret") // March 2022
				{
					sprint(self, #PRINT_HIGH, "This base-turret has got its range increased.\n");
				}


			}
			else if (hackThis == #IMPROVED_TWO) //- ICE level 1
			{
				sprint(self, #PRINT_HIGH, "You add a ÏÂˆÂÏ  ICE to the ");
				sprint(self, #PRINT_HIGH, st);
				sprint(self, #PRINT_HIGH,".\n");

				if (self!=targ.real_owner && targ.classname != "monster_turret")
				{
					sprint(targ.real_owner, #PRINT_HIGH, self.netname);
					sprint(targ.real_owner, #PRINT_HIGH," adds a ÏÂˆÂÏ  ICE to your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH, ".\n");
				}

			}
			else if (hackThis == #IMPROVED_FIVE) //- ICE level 2
			{
				sprint(self, #PRINT_HIGH, "You add a ÏÂˆÂÏ  ICE to the ");
				sprint(self, #PRINT_HIGH, st);
				sprint(self, #PRINT_HIGH,".\n");

				if (self!=targ.real_owner && targ.classname != "monster_turret")
				{
					sprint(targ.real_owner, #PRINT_HIGH, self.netname);
					sprint(targ.real_owner, #PRINT_HIGH," adds a ÏÂˆÂÏ  ICE to your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH, ".\n");
				}

			}
			else if (hackThis == #IMPROVED_SIX) //- ICE level 3
			{
				sprint(self, #PRINT_HIGH, "You add a ÏÂˆÂÏ  ICE to the ");
				sprint(self, #PRINT_HIGH, st);
				sprint(self, #PRINT_HIGH,".\n");

				if (self!=targ.real_owner && targ.classname != "monster_turret")
				{
					sprint(targ.real_owner, #PRINT_HIGH, self.netname);
					sprint(targ.real_owner, #PRINT_HIGH," adds a ÏÂˆÂÏ  ICE to your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH, ".\n");
				}

			}
			else if (hackThis == #IMPROVED_THREE && targ.classname == "monster_turret") // March 2022
			{
				sprint(self, #PRINT_HIGH, "You enhance the armour of the ");
				sprint(self, #PRINT_HIGH, st);
				sprint(self, #PRINT_HIGH,".\n");

				targ.health = targ.max_health *2; // STAL backport: own branch, CuTF 09 armor code kept below
			}
			else if (hackThis == #IMPROVED_THREE)
			{
				sprint(self, #PRINT_HIGH, "You enhance the armour of the ");
				sprint(self, #PRINT_HIGH, st);
				sprint(self, #PRINT_HIGH,".\n");
					
				if (self!=targ.real_owner)
				{
					sprint(targ.real_owner, #PRINT_HIGH, self.netname);
					sprint(targ.real_owner, #PRINT_HIGH," enhances the armour of your ");
					sprint(targ.real_owner, #PRINT_HIGH, st);
					sprint(targ.real_owner, #PRINT_HIGH, ".\n");
				}
				
				local float num;				
				
				num=targ.health/targ.max_health;
				targ.max_health=floor(targ.max_health*1.5); //WK 1-7-7 Toned down hacking, 2
				targ.health=num*targ.max_health;
				
			}
			else if (hackThis == #IMPROVED_SEVEN)
			{
				if (targ.classname=="building_sensor")
				{
					sprint(self, #PRINT_HIGH, "The sensor will be able to uncover thieves now.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, "your motion sensor can now uncover thieves after ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, "'s hack.\n");
					}
				}
			}
			else if (hackThis == #IMPROVED_FOUR)
			{
				if (targ.classname=="building_dispenser")
				{
					sprint(self, #PRINT_HIGH, "The dispenser has been upgraded.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, "your dispenser has been upgraded by ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, "\n");
					}
				}
				else if (targ.classname=="building_sensor")
				{
					sprint(self, #PRINT_HIGH, "The sensor will be able to uncover spies now.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, "your motion sensor can now detect spies after ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, "'s hack.\n");
					}
				}
				else if (targ.classname=="building_teleporter")
				{
					sprint(self, #PRINT_HIGH, "The teleporter had its range increased.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, "your teleporter had its range increased by ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, "'s hack.\n");
					}
				}
				else if (targ.classname=="building_fieldgen")
				{
					sprint(self, #PRINT_HIGH, "The field generator had its range increased.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, "your field generator had its range increased by ");
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, "'s hack.\n");
					}
				}
				else if (targ.classname=="building_tesla")
				{
					sprint(self, #PRINT_HIGH, "The tesla has a better chip-set now.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, " enhances your tesla main circuits.\n");
					}
				}
				else if (targ.classname=="building_miniturret")
				{
					sprint(self, #PRINT_HIGH, "The mini-turret has a better chip-set now.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, " enhances your mini-turret main circuits.\n");
					}
				}
				else if (targ.classname=="building_sentrygun")
				{
					sprint(self, #PRINT_HIGH, "The sentry gun has a better chip-set now.\n");
					
					if (self!=targ.real_owner)
					{
						sprint(targ.real_owner, #PRINT_HIGH, self.netname);
						sprint(targ.real_owner, #PRINT_HIGH, " enhances your sentry gun main circuits.\n");
					}
				}
				else if (targ.classname=="monster_turret") // March 2022
				{
					sprint(self, #PRINT_HIGH, "This base-turret has a better chip-set now.\n");
				}
			}
			else
			{
				sprint(self, #PRINT_HIGH, "BUG!: unknown hack value BUG! (wtf u hacked)\n");
				RPrint(self.netname);
				RPrint(" just made an unknown hack. (bug)\n");
			}
		}
	}
	
	//else
	//	sprint(self, #PRINT_HIGH, "There is nothing there to hack!\n");
};

float(entity hacked, float r, float disfactor) ReturnFHackDelay;

// SB hax0r tool - Cyber Interface
// OfN - Rewritten
void(float input) InitiateInterface =
{
	local entity te;

	if (!visible5(self,self.hack_target))
	{
		sprint(self, #PRINT_HIGH, "You are not connected to the target.\n");
		self.hack_target=world;
		return;
	}

	// DOUBLE CHECK, THIS ONE AFTER MENU, THE OTHER ON JOB_HACKER //
	if (self.is_feigning)
	{
		sprint(self, #PRINT_HIGH, "You cannot hack while feigning.\n");
		return;
	}
	if (self.is_detpacking || self.is_toffingadet)
	{
		sprint(self, #PRINT_HIGH, "You can't hack something while setting a detpack.\n");
		return;
	}
	if (self.is_building)
	{
		sprint(self, #PRINT_HIGH, "You can't hack while building!\n");
		return;
	}
	// October 2020
	if (self.is_cameraviewing)
	{
		sprint(self,#PRINT_HIGH, "You can't hack while viewing through your security camera!\n");
		return;
	}
	// DOUBLE CHECK, THIS ONE AFTER MENU, THE OTHER ON JOB_HACKER //

	local float distancefactor;
	distancefactor = GetDistanceFactor(self, self.hack_target);
	if (distancefactor == -1)
	{
		sprint(self,#PRINT_HIGH,"Target machine is too far away!\n");
		return;
	}

	self.is_haxxxoring = 1;
	
	te = spawn();
	te.owner = self;
	te.classname = "timer";
	te.origin = self.hack_target.origin;
	te.nextthink = time + 0.5;
	
	te.has_holo = self.hack_target.team_no; // checked on think to break hacking if changes of team
	
	te.has_camera = itob(input);
	
	if (!Teammate(self.hack_target, self))
	{			 
		te.heat = ReturnHackDelay(self.hack_target, input, distancefactor);
		
		if (GetICELevel(self.hack_target)==1) // if it has a level1 ice add more delay to the hack
			te.heat=te.heat*2.5;

		local string st;
		st=GetBuildingName(self.hack_target);

		teamprefixsprint(self.team_no,self);

		if (self.hack_target.classname == "monster_turret")
			teamsprint6(self,self.netname," started to hack an enemy ",st,"\n","","");
		else
			teamsprint6(self,self.netname," started to hack ",self.hack_target.real_owner.netname,"'s ",st,"\n");

		/*local float dist;
		dist = vlen(self.origin - self.hack_target.origin);
		if (dist > #HAX_UNSTABLEDIST)
		{
			sprint(self,#PRINT_HIGH,"Connection unstable, it will take longer...");
			te.heat=te.heat*2;
		}*/
	}
	else
	{	 
		te.heat = ReturnFHackDelay(self.hack_target, input, distancefactor);
		if (input==2 && self.hack_target.all_active & #IMPROVED_TWO)
		{
			te.has_camera=#IMPROVED_FIVE;
			if (self.hack_target.all_active & #IMPROVED_FIVE)
				te.has_camera=#IMPROVED_SIX;
		}

		if (input==8) te.has_camera=-1;
	}

	
	te.martyr_enemy = self.hack_target;
	te.enemy = self;
	te.message = self.hack_target.classname;
	te.think = SBHackDotTimerThink;
	
	self.tfstate = self.tfstate | #TFSTATE_CANT_MOVE;
	TeamFortress_SetSpeed(self);
	
	if (te.has_camera==-1)
		sprint (self, #PRINT_HIGH, "Scanning device for enemy modifications or damage...\n");
	else
		sprint (self, #PRINT_HIGH, "You immerse yourself in the cybernet...\n");

	sound(self.hack_target,#CHAN_MISC,"weapons/cambeep.wav",1, #ATTN_NORM);
	
	if (skillset_neo) te.heat = te.heat * 0.5; // STAL: neo mode halfs hack time
	local string tstrs;
	tstrs = ftos(rint(te.heat));
	tstrs = colstr(tstrs,#COLSTR_NUMBERV);
	sprint(self, #PRINT_HIGH,"The process will take ",tstrs," seconds.\n");
	makeImmune(self,time + te.heat); //- OfN - WORKS? yup

	te.ltime = te.heat;
	te.option = 1; // For % display
	self.hack_target=te;
};

float (entity hacked) GetICELevel =
{
	local float retval;
	retval=0;

	if (hacked.all_active & #IMPROVED_TWO)
		retval=1;
	if (hacked.all_active & #IMPROVED_FIVE)
		retval=2;
	if (hacked.all_active & #IMPROVED_SIX)
		retval=3;
	
	return retval;
	
};

float(entity hacked, float r, float disfactor) ReturnHackDelay =
{
	if (hacked.classname == "player")
		return 5; // cyberaug hack
	else if (hacked.classname == "building_dispenser")
	{
		if (r == 1)
			//return 3;
			return #EHAX_DISPENSER_1*disfactor;
		else if (r == 2)
			//return 6;
			return #EHAX_DISPENSER_2*disfactor;
		else if (r == 3)
			//return 3;
			return #EHAX_DISPENSER_3*disfactor;
		else
			//return 4;
			return #EHAX_DISPENSER_4*disfactor;
	}
	else if (hacked.classname == "building_sentrygun")
	{
		if (r == 1)
			//return 3;
			return #EHAX_SENTRY_1*disfactor;
		else if (r == 2)
			//return 5;
			return #EHAX_SENTRY_2*disfactor;
		else if (r == 3)
			//return 4;
			return #EHAX_SENTRY_3*disfactor;
		else
			//return 12;
			return #EHAX_SENTRY_4*disfactor;
	}
	else if (hacked.classname == "building_tesla")
	{
		if (r == 1)
			//return 8;
			return #EHAX_TESLA_1*disfactor;
		else if (r == 2)
			//return 6;
			return #EHAX_TESLA_2*disfactor;
		else if (r == 3)
			//return 7;
			return #EHAX_TESLA_3*disfactor;
		else
			//return 15;
			return #EHAX_TESLA_4*disfactor;
	}
	else if (hacked.classname == "building_miniturret")
	{
		if (r == 1)
			//return 8;
			return #EHAX_MINIT_1*disfactor;
		else if (r == 2)
			//return 6;
			return #EHAX_MINIT_2*disfactor;
		else if (r == 3)
			//return 7;
			return #EHAX_MINIT_3*disfactor;
		else
			//return 15;
			return #EHAX_MINIT_4*disfactor;
	}
	else if (hacked.classname == "building_sensor")
	{
		if (r == 1)
			//return 5;
			return #EHAX_SENSOR_1*disfactor;
		else if (r == 2)
			return #EHAX_SENSOR_2*disfactor;
		else if (r == 3)
			return #EHAX_SENSOR_3*disfactor;
		else 
			return #EHAX_SENSOR_4*disfactor;
	}
	else if (hacked.classname == "building_camera")
	{
		if (r == 1)
			//return 5;
			return #EHAX_CAMERA_1*disfactor;
		else if (r == 2)
			//return 2;
			return #EHAX_CAMERA_2*disfactor;
		else if (r == 3)
			//return 6;
			return #EHAX_CAMERA_3*disfactor;
		else
			//return 5;
			return #EHAX_CAMERA_4*disfactor;
	}
	else if (hacked.classname == "building_teleporter")
	{
		if (r == 1)
			//return 3;
			return #EHAX_TELEPORTER_1*disfactor;
		else if (r == 2)
			//return 7;
			return #EHAX_TELEPORTER_2*disfactor;
		else if (r == 3)
			//return 5;
			return #EHAX_TELEPORTER_3*disfactor;
		else
			//return 2;
			return #EHAX_TELEPORTER_4*disfactor;
	}
    else if (hacked.classname == "building_fieldgen")
	{
		if (r == 1)
			//return 3;
			return #EHAX_FIELDGEN_1*disfactor;
		else if (r == 2)
			//return 7;
			return #EHAX_FIELDGEN_2*disfactor;
		else if (r == 3)
			//return 5;
			return #EHAX_FIELDGEN_3*disfactor;
		else
			//return 2;
			return #EHAX_FIELDGEN_4*disfactor;
	}
	// March 2022
	else if (hacked.classname == "monster_turret")
	{
		if (r == 1)
			return #EHAX_TURRET_1*disfactor;
		else if (r == 2)
			return #EHAX_TURRET_2*disfactor;
		else if (r == 3)
			return #EHAX_TURRET_3*disfactor;
		else
			return #EHAX_TURRET_4*disfactor;
	}

	return 512; // Shouldn't happen ever
};

float(entity hacked, float r, float disfactor) ReturnFHackDelay =
{
	if (hacked.classname == "player")
		return 5; // cyberaug hack
    else if (r == 8) return #FHAX_REPAIR * disfactor;// return 8; // repairing..
	else if (r == 2 && IsBuilding(hacked))
    {
        if (!(hacked.all_active & #IMPROVED_TWO))
            //return 20; // level 1 ICE lasts for 20 seconds always
			return #FHAX_ICE1*disfactor;
        if (!(hacked.all_active & #IMPROVED_FIVE))
            //return 25; // level 2 ICE lasts for 25 seconds always
			return #FHAX_ICE2*disfactor;
        if (!(hacked.all_active & #IMPROVED_SIX))
            //return 30;    
			return #FHAX_ICE3*disfactor;
    }
    else if (hacked.classname == "building_dispenser")
	{
		if (r == 1)
			//return 15;
			return #FHAX_DISPENSER_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 10;
			return #FHAX_DISPENSER_2 * disfactor;
		else
			//return 30;
			return #FHAX_DISPENSER_3 * disfactor;
	}
	else if (hacked.classname == "building_sentrygun")
	{
		if (r == 1)
			//return 10;
			return #FHAX_SENTRY_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 25;
			return #FHAX_SENTRY_2 * disfactor;
		else
			//return 30;
			return #FHAX_SENTRY_3 * disfactor;
	}
	else if (hacked.classname == "building_tesla")
	{
		if (r == 1)
			//return 10;
			return #FHAX_TESLA_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 25;
			return #FHAX_TESLA_2 * disfactor;
		else
			//return 30;
			return #FHAX_TESLA_3 * disfactor;
	}
	else if (hacked.classname == "building_miniturret")
	{
		if (r == 1)
			//return 10;
			return #FHAX_MINIT_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 25;
			return #FHAX_MINIT_2 * disfactor;
		else
			//return 30;
			return #FHAX_MINIT_3 * disfactor;
	}
	else if (hacked.classname == "building_sensor")
	{
		if (r == 1)
			//return 20;
			return #FHAX_SENSOR_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 10;
			return #FHAX_SENSOR_2 * disfactor;
		else //if (r == 4)
			//return 25;
			return #FHAX_SENSOR_3 * disfactor;
        //else
        //    return 8;
	}
	else if (hacked.classname == "building_camera")
	{
		if (r == 1)
			//return 20;
			return #FHAX_CAMERA_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else // if (r == 3)
			//return 20;
			return #FHAX_CAMERA_2 * disfactor;
		//else
		//	return 8;
	}
	else if (hacked.classname == "building_teleporter")
	{
		if (r == 1)
			//return 5;
			return #FHAX_TELEPORTER_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 20;
			return #FHAX_TELEPORTER_2 * disfactor;
		else// if (r == 4)
			//return 30;
			return #FHAX_TELEPORTER_3 * disfactor;
        //else
        //    return 8;
        
	}
    else if (hacked.classname == "building_fieldgen")
	{
		if (r == 1)
			//return 10;
			return #FHAX_FIELDGEN_1 * disfactor;
//		else if (r == 2)
//			return 30;
		else if (r == 3)
			//return 15;
			return #FHAX_FIELDGEN_2 * disfactor;
		else// if (r == 4)
			//return 20;
			return #FHAX_FIELDGEN_3 * disfactor;
        //else
        //    return 8;
        
	}
	else if (hacked.classname == "monster_turret")
	{
		if (r == 1)
			return #FHAX_TURRET_1 * disfactor;
		else if (r == 3)
			return #FHAX_TURRET_2 * disfactor;
		else
			return #FHAX_TURRET_3 * disfactor;
	}

    return 999; // hehe, punishment to the bug generator :)
};

float() CheckHaxxx =
{
	local float retval;
	retval = #TRUE;
		
	if (self.martyr_enemy == world) // BUG!
		retval = #FALSE;
	// STAL backport: map turrets pass (modern Prozac comments this check out)
	else if (!(IsBuilding(self.martyr_enemy)) && self.martyr_enemy.classname != "monster_turret") // BUG! 2
		retval = #FALSE;
	else if (self.martyr_enemy.health <= 0)
	{
		sprint (self.owner, #PRINT_HIGH, "Your target has been destroyed!\n");
		
		if (self.has_camera != -2)
		{
			lastbrokenhax_deviceclassname = self.message;//martyr_enemy.classname;
			deathmsg=#DMSG_CYBERNET;
			TF_T_Damage(self.owner, self.owner, self.martyr_enemy, self.owner.health + 10, #TF_TD_IGNOREARMOUR, #TF_TD_OTHER);
			sound (self.owner, #CHAN_MISC, "effects/crunch.wav", 1, #ATTN_NONE);
		}

		retval = #FALSE;
	}
	else if (self.martyr_enemy.team_no != self.has_holo) // target switched team? if so.. abort
	{
		sprint (self.owner, #PRINT_HIGH, "The communication has been lost!\n");
		retval = #FALSE;
	}
	else if (self.has_camera == -2)
	{
		retval = #TRUE;
	}
	else if (Teammate(self.martyr_enemy, self.owner) && self.martyr_enemy.all_active & self.has_camera && self.has_camera != -1)
	{
		sprint (self.owner, #PRINT_HIGH, "Somebody improved that first.\n");
		retval = #FALSE;
	}
	else if (!Teammate(self.martyr_enemy, self.owner) && self.martyr_enemy.is_malfunctioning & self.has_camera)
	{
		sprint (self.owner, #PRINT_HIGH, "Somebody screwed that up first! heh\n");
		retval = #FALSE;
	}

	if (!retval)
	{
		self.owner.is_haxxxoring = 0;
		self.owner.tfstate = self.owner.tfstate - (self.owner.tfstate & #TFSTATE_CANT_MOVE);
		TeamFortress_SetSpeed(self.owner);
		self.think = SUB_Remove;
		self.nextthink = time + 0.1;
		dremove(self);
	}

	return retval;
};

#ifdef SPRITE_BINARY_HACKING

float(entity thing) GetZOffsetForBuilding =
{
	local float retval;

	retval = thing.origin_z;
	if (thing.classname == "building_tesla" && self.martyr_enemy.tf_items & #NIT_TURRET)
		retval = retval - 7; // - 32;
	else if (thing.classname == "building_tesla")
		retval = retval + 7; // + 32;
	else if (thing.classname == "building_sentrygun" && self.martyr_enemy.tf_items & #NIT_TURRET)
		retval = retval - 16;
	else if (thing.classname == "building_sentrygun")
		retval = retval + 16;
    else if (thing.classname == "building_dispenser")
		retval = retval + 16;
    else if (thing.classname == "building_fieldgen")
		retval = retval + 32;
	
	return retval;
};

void() BinaryThink =
{
	self.nextthink = time + 0.1;

	local float distancef;

	distancef = vlen(self.origin - self.martyr_enemy.origin);

	if (distancef < 25 || (self.martyr_enemy.classname == "building_fieldgen" && distancef < 36 ) ) // 32 better?
	{
		dremove(self);
		return;
	}

	if (self.enemy.classname != "player" || self.enemy.health <= 0 || self.martyr_enemy.health <= 0 || self.owner.classname != "timer")
	{
		dremove(self);
		return;
	}

	// If this check gets a bigger distance than before assume we went beyond building and remove us
	if (distancef > self.material)
	{
		dremove(self);
		return;
	}

	self.material = distancef;

	if (self.ltime + #MAXALIVE_BINARY_SPRITE < time)
		dremove(self);	
};
#endif

void() SBHackDotTimerThink =
{	
	#ifdef SPRITE_BINARY_HACKING
	if (!HasJobAndActive(self.enemy, #JOB_THIEF))
	if (self.heat > 2)
	{
		local entity binspr;
		binspr = spawn();
		binspr.owner = self;
		binspr.mdl = "progs/binary3.spr";
		setmodel(binspr, binspr.mdl);
		//setsize(binspr,'-8 -8 -8','8 8 8');
		setsize(binspr,'0 0 0','0 0 0');
		setorigin(binspr, self.enemy.origin);
		binspr.movetype = #MOVETYPE_NOCLIP;//#MOVETYPE_FLY;
		binspr.takedamage = #DAMAGE_NO;
		binspr.solid = #SOLID_NOT;
		
		#ifdef HACK_COLOR_SPRITE
		if (self.has_camera == -1) // Hack repair is white
		{
			binspr.frame = 0;
			if (random()<0.5)
				binspr.frame = 1;
		}
		else
		{
			if (random() < 0.5)
				binspr.frame = 2 + (self.martyr_enemy.real_owner.team_no - 1);
			else
				binspr.frame = 6 + (self.martyr_enemy.real_owner.team_no - 1);
		}
		#else
		binspr.frame = 0;
		if (random()<0.5)
			binspr.frame = 1;
		#endif

		binspr.ltime = time;

		binspr.think = BinaryThink;
		binspr.nextthink = time + 0.1;

		local vector vec3, vecOffsetOrig;
		vecOffsetOrig = self.martyr_enemy.origin;

		vecOffsetOrig_z = GetZOffsetForBuilding(self.martyr_enemy);

		//vec3 = normalize((self.martyr_enemy.origin+'0 0 16') - self.enemy.origin);
		vec3 = normalize(vecOffsetOrig - self.enemy.origin);

		binspr.enemy = self.enemy;
		binspr.martyr_enemy = self.martyr_enemy;

		binspr.velocity = vec3*150;
		binspr.material = 8192;
	}
	#endif
	
	if (CheckHaxxx() == #FALSE) return;

    local vector org;    
  
    if (random() < 0.2) // 2020 was 0.4 -ofn was 0.3
	{
		org = self.martyr_enemy.origin;
		if (self.martyr_enemy.classname == "building_tesla" && self.martyr_enemy.tf_items & #NIT_TURRET)
			org_z = org_z - 7; // - 32;
		else if (self.martyr_enemy.classname == "building_tesla")
			org_z = org_z + 7; // + 32;
		else if (self.martyr_enemy.classname == "building_sentrygun" && self.martyr_enemy.tf_items & #NIT_TURRET)
			org_z = org_z - 16;
		else if (self.martyr_enemy.classname == "building_sentrygun")
			org_z = org_z + 16;
        else if (self.martyr_enemy.classname == "building_dispenser")
			org_z = org_z + 16;
	    else if (self.martyr_enemy.classname == "building_fieldgen")
			org_z = org_z + 32;

        if (random() < 0.20)
        {
            WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
            WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
            WriteByte (#MSG_MULTICAST, 4); // Original 3
                        
            WriteCoord (#MSG_BROADCAST, org_x);
            WriteCoord (#MSG_BROADCAST, org_y);
            WriteCoord (#MSG_BROADCAST, org_z);
            multicast (org, #MULTICAST_PVS);
            MuzzleFlash(self.martyr_enemy);
        }
        else
        {        
            WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
            WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
            WriteByte (#MSG_MULTICAST, 3); // Original 3
            
            WriteCoord (#MSG_BROADCAST, org_x);
            WriteCoord (#MSG_BROADCAST, org_y);
            WriteCoord (#MSG_BROADCAST, org_z);
            multicast (org, #MULTICAST_PVS);
        }                    
	}
	
	if (1-((self.ltime - self.heat)/self.ltime) < 0.75 && self.option == 1)
	{
		StartEffectColorText(self.enemy,#PRINT_HIGH,1);

		sprint(self.enemy, #PRINT_HIGH,"Hack at 25"); 

		EndColoredText(self.enemy,#PRINT_HIGH);

		sprint(self.enemy, #PRINT_HIGH,"• ...\n");
		
		self.option = 0.75;
	}
	else if (1-((self.ltime - self.heat)/self.ltime) < 0.5 && self.option == 0.75)
	{
		StartEffectColorText(self.enemy,#PRINT_HIGH,0.75);

		sprint(self.enemy, #PRINT_HIGH,"Hack at 50"); 

		EndColoredText(self.enemy,#PRINT_HIGH);

		sprint(self.enemy, #PRINT_HIGH,"• ...\n");
		
		self.option = 0.5;
	}
	else if (1-((self.ltime - self.heat)/self.ltime) < 0.25 && self.option == 0.5)
	{
		StartEffectColorText(self.enemy,#PRINT_HIGH,0.5);

		sprint(self.enemy, #PRINT_HIGH,"Hack at 75"); 

		EndColoredText(self.enemy,#PRINT_HIGH);

		sprint(self.enemy, #PRINT_HIGH,"• ...\n");
		
		self.option = 0.25;
	}
	else if (1-((self.ltime - self.heat)/self.ltime) < 0.12 && self.option == 0.25)
	{
		StartEffectColorText(self.enemy,#PRINT_HIGH,0.25);
		
		sprint(self.enemy, #PRINT_HIGH,"Hack at 88"); 

		EndColoredText(self.enemy,#PRINT_HIGH);

		sprint(self.enemy, #PRINT_HIGH,"• ... ®almost done©\n");
		self.option = 0;
	}


	self.heat = self.heat - 0.5;
	
	if (self.heat <= 0)
	{
		StartEffectColorText(self.enemy,#PRINT_HIGH,0.0001);
		
		sprint(self.enemy, #PRINT_HIGH,"Hack completed 100"); 

		EndColoredText(self.enemy,#PRINT_HIGH);

		sprint(self.enemy, #PRINT_HIGH,"•\n");
		SBFireInterface();
		return;
	}
	
	self.nextthink = time + 0.5;
};

float(entity ent) AliveMTF_Turret;

void() JobHacker =
{
	local vector source;
	
	SetSpecificJobFinished(self, #JOB_HACKER, time + #HACKER_ATTEMPTRATE);

	if (self.is_haxxxoring)
	{		
		if (self.hack_target.has_camera == -2) return; // if we ralready aborting a hack...
		sprint(self, #PRINT_HIGH, "Aborting hack...\n");
		self.hack_target.heat = 1 + 2 * random();
		self.hack_target.has_camera = -2;
		return;
	}
	if (self.is_feigning)
	{
		sprint(self, #PRINT_HIGH, "You cannot hack while feigning.\n");
		return;
	}
	if (self.is_detpacking || self.is_toffingadet)
	{
		sprint(self, #PRINT_HIGH, "You can't hack something while setting a detpack.\n");
		return;
	}
	if (self.is_building)
	{
		sprint(self, #PRINT_HIGH, "You can't hack while building!\n");
		return;
	}	 

	// October 2020
	if (self.is_cameraviewing)
	{
		sprint(self,#PRINT_HIGH, "You can't hack while viewing through your security camera!\n");
		return;
	}

	source = self.origin + '0 0 16';

	// January 2024
	makevectors(self.v_angle);
	// End January 2024

	traceline (source, source + v_forward*500, #TL_ANY_SOLID, self);

	local float isAliveTurret; // Thanks for the CPQCCX fix pulse!
	isAliveTurret = AliveMTF_Turret(trace_ent);
	
	//if ( (IsBuilding(trace_ent) && trace_ent.classname != "building_sentrygun_base") || trace_ent.classname == "player")
	if ( ((IsBuilding(trace_ent) || isAliveTurret) && trace_ent.classname != "building_sentrygun_base") || trace_ent.classname == "player")
	{
		if (!Teammate(trace_ent, self))
		{
			if (trace_ent.is_malfunctioning == #SCREWUP_ONE + #SCREWUP_TWO + #SCREWUP_THREE + #SCREWUP_FOUR)
			{
				sprint(self, #PRINT_HIGH, "You couldn't possibly screw that up more than it already is.\n");
				return;
			}
			else if ((IsBuilding(trace_ent) || isAliveTurret) && trace_ent.classname != "building_sentrygun_base")
			{
				self.current_menu = #MENU_E_HACK;
				self.menu_count = #MENU_REFRESH_RATE;
			}				
		}
		else if ((IsBuilding(trace_ent) || isAliveTurret) && trace_ent.classname != "building_sentrygun_base")
		{
			self.current_menu = #MENU_F_HACK;
			self.menu_count = #MENU_REFRESH_RATE;
		}


		self.hack_target = trace_ent;

		if (trace_ent.classname=="player")
		{
			if (!(trace_ent.cutf_items & #CUTF_CYBERAUG))
			{
				sprint(self, #PRINT_HIGH, "You can't hack him.\n");
				ResetMenu();
				self.hack_target=world;
				return;
			}
		
			sprint (self, #PRINT_HIGH, "\nScanning for cyberaug equipment...\n");
			InitiateInterface(0);
			ResetMenu();
		}
		else
		{
			sprint (self, #PRINT_HIGH, "\nEstablishing connection...\n");
			
			local string st;

			st=GetBuildingName(self.hack_target);
			
			sprint (self, #PRINT_HIGH, "Target Ù˘Â: ");
			sprint (self, #PRINT_HIGH, st);
			sprint (self, #PRINT_HIGH, "\nTarget Ô˜ÓÂÚ: "); 	   
			sprint (self, #PRINT_HIGH, self.hack_target.real_owner.netname);
			
			if (Teammate(self, self.hack_target))
				sprint (self, #PRINT_HIGH, "\nFriendly device.\n");
			else
				sprint (self, #PRINT_HIGH, "\n≈ÓÂÌ˘ device!\n");

			// Create Lightning Signal
			msg_entity = self;
			WriteByte (#MSG_ONE, #SVC_TEMPENTITY);
			WriteByte (#MSG_ONE, #TE_LIGHTNING2);
			WriteEntity (#MSG_ONE, self);
			WriteCoord (#MSG_ONE, self.origin_x);
			WriteCoord (#MSG_ONE, self.origin_y);
			WriteCoord (#MSG_ONE, self.origin_z);
			WriteCoord (#MSG_ONE, self.hack_target.origin_x);
			WriteCoord (#MSG_ONE, self.hack_target.origin_y);
			WriteCoord (#MSG_ONE, self.hack_target.origin_z);
			
			// flash machine - Nah..
			/*WriteByte (#MSG_MULTICAST, #SVC_MUZZLEFLASH);
			WriteEntity (#MSG_MULTICAST, self.hack_target);
			multicast (self.hack_target.origin, #MULTICAST_PVS);*/

			stuffcmd(self,"playvol misc/ffact.wav 0.4\n");

			BackFlash(self,1);
		}
	}
	else
	{
		sprint (self, #PRINT_HIGH, "There is nothing there to hack!\n");
		CuTFMenuSound(#MENUSOUND_WRONG);
		return;
	}
	
};

