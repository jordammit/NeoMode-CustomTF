/*=======================================================//
// colortxt.QC - CustomTF 3.2.OfN         - 19/04/2022 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This QC contains all the color text-related source code
---------------------------------------------------------//
 Ok, this is 2022 - So colored text functions... (won't 
 work on original fuh, but will do in most modern engines 
 like EZQuake and FTE clients, or ProzacQW ^_^)
=========================================================*/

//=======================================================
// COLOR TEXT DEFINITIONS (tweakable values)

// RGB values for team colors, team1 is blue, team2 is red, etc... not to confuse. 0 to 15
// Blue Team (team 1)
#define TXTCOL_TEAM1_RED    4
#define TXTCOL_TEAM1_GREEN  4
#define TXTCOL_TEAM1_BLUE  15
// Red Team (team 2)
#define TXTCOL_TEAM2_RED   15
#define TXTCOL_TEAM2_GREEN  3
#define TXTCOL_TEAM2_BLUE   3
// Yellow Team (team 3)
#define TXTCOL_TEAM3_RED   14
#define TXTCOL_TEAM3_GREEN 13
#define TXTCOL_TEAM3_BLUE   0
// Green Team (team 4)
#define TXTCOL_TEAM4_RED    4
#define TXTCOL_TEAM4_GREEN 13
#define TXTCOL_TEAM4_BLUE   5

// RGB values for no-dmg/effect to full damage effect, for emp's/detpack's and crusader dispels among other stuff. 0 to 1 floats
// No damage/effect indicator color
#define TXTCOL_NODMG_RED     0.25
#define TXTCOL_NODMG_GREEN   0.5
#define TXTCOL_NODMG_BLUE    1
// Minimum effect indicator color
#define TXTCOL_MINDMG_RED    0.25
#define TXTCOL_MINDMG_GREEN  0.75
#define TXTCOL_MINDMG_BLUE   0
// Maximum shade of damage/effect indicator color
#define TXTCOL_MAXDMG_RED    1
#define TXTCOL_MAXDMG_GREEN  0.25
#define TXTCOL_MAXDMG_BLUE   0

// RGB values for purple effect shade tone. 0 to 1 floats
// Reddish shade color tone
#define TXTCOL_MINPURPLE_RED    1
#define TXTCOL_MINPURPLE_GREEN  0
#define TXTCOL_MINPURPLE_BLUE   0.2
// Blueish shade color tone
#define TXTCOL_MAXPURPLE_RED    0.3
#define TXTCOL_MAXPURPLE_GREEN  0.2
#define TXTCOL_MAXPURPLE_BLUE   1

// END COLOR TEXT DEFINITIONS
//=======================================================

// Function forward declarations
//none

//===================================================================================================
// Basic bare-bone of the color system, translates an integer from 0 to 15 to its hexadecimal form

string(float colorchar) TranslateToColorChar =
{
	if (colorchar == 0)
		return "0";
	if (colorchar == 1)
		return "1";
	if (colorchar == 2)
		return "2";
	if (colorchar == 3)
		return "3";
	if (colorchar == 4)
		return "4";
	if (colorchar == 5)
		return "5";
	if (colorchar == 6)
		return "6";
	if (colorchar == 7)
		return "7";
	if (colorchar == 8)
		return "8";
	if (colorchar == 9)
		return "9";
	if (colorchar == 10)
		return "a";
	if (colorchar == 11)
		return "b";
	if (colorchar == 12)
		return "c";
	if (colorchar == 13)
		return "d";
	if (colorchar == 14)
		return "e";
	if (colorchar == 15)
		return "f";
	
	return "f";
};

//======================================================================================
// Returns a formatted string to be able to start a color text, with 0-15 as input

string(float red, float green, float blue) GetColoredStartStringHex =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return "";

	local string result, tmps;

	result = "&c";
	
	tmps = TranslateToColorChar(red);
	result = strcat(result, tmps);
	
	tmps = TranslateToColorChar(green);
	result = strcat(result, tmps);

	tmps = TranslateToColorChar(blue);
	result = strcat(result, tmps);

	return result;
#else
	return "";
#endif
};

//===============================================================================
// Same as the previous, but takes 0.0 to 1.0 floats as input

string(float red, float green, float blue) GetColoredStartStringFloat =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return "";

	local string result, tmps;
	local float tmpf;

	result = "&c";
	
	tmpf = rint(red*15);
	tmps = TranslateToColorChar(tmpf);
	result = strcat(result, tmps);
	
	tmpf = rint(green*15);
	tmps = TranslateToColorChar(tmpf);
	result = strcat(result, tmps);

	tmpf = rint(blue*15);
	tmps = TranslateToColorChar(tmpf);
	result = strcat(result, tmps);

	return result;
#else
	return "";
#endif
};

//============================================================================================
// Takes 0-15 as input, starts colored text mode

void(entity client, float priority, float red, float green, float blue) StartColoredTextHex =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	local string tcolor;

	tcolor = GetColoredStartStringHex(red, green, blue);

	if (!client)
		bprint(priority, tcolor);
	else
		sprint(client, priority, tcolor);
#endif
};

//===========================================================================================
// Same as previous but takes a 0.0 to 1.0 float as input

void(entity client, float priority, float red, float green, float blue) StartColoredTextFloat =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	red = rint(red * 15);
	green = rint(green * 15);
	blue = rint(blue * 15);

	StartColoredTextHex(client, priority, red, green, blue);
#endif
};

//===========================================================
// Returns to non-colored text mode

void(entity client, float priority) EndColoredText =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	if (!client)
		bprint(priority, "&r");
	else
		sprint(client, priority, "&r");
#endif
};

//============================================================================
// Starts team-color mode, takes team number as input

void(entity client, float priority, float i) StartTeamColorText = 
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	if (i == 1)
		StartColoredTextHex(client, priority, #TXTCOL_TEAM1_RED, #TXTCOL_TEAM1_GREEN, #TXTCOL_TEAM1_BLUE);
	else if (i == 2)
		StartColoredTextHex(client, priority, #TXTCOL_TEAM2_RED, #TXTCOL_TEAM2_GREEN, #TXTCOL_TEAM2_BLUE);
	else if (i == 3)
		StartColoredTextHex(client, priority, #TXTCOL_TEAM3_RED, #TXTCOL_TEAM3_GREEN, #TXTCOL_TEAM3_BLUE);
	else if (i == 4)
		StartColoredTextHex(client, priority, #TXTCOL_TEAM4_RED, #TXTCOL_TEAM4_GREEN, #TXTCOL_TEAM4_BLUE);
#endif
};

//===================================================================================================================================
// Starts effect indicator color, basically blue if no damage/effect, and shades of green to red as effect increases progressively

void(entity client, float priority, float i) StartEffectColorText =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	local float red, green, blue;

	if (i <= 0)
		StartColoredTextFloat(client, priority, #TXTCOL_NODMG_RED, #TXTCOL_NODMG_GREEN, #TXTCOL_NODMG_BLUE);
	else
	{
		red = TranslateRange(#TXTCOL_MINDMG_RED, #TXTCOL_MAXDMG_RED, 0, 1, i, #TR_MODE_BOUNDVAL);
		green = TranslateRange(#TXTCOL_MINDMG_GREEN, #TXTCOL_MAXDMG_GREEN, 0, 1, i, #TR_MODE_BOUNDVAL);
		blue = TranslateRange(#TXTCOL_MINDMG_BLUE, #TXTCOL_MAXDMG_BLUE, 0, 1, i, #TR_MODE_BOUNDVAL);

		StartColoredTextFloat(client, priority, red, green, blue);
	}
#endif
};

//=========================================================================================
// Starts purple shade color, shades from reddish purple to blueish purple

void(entity client, float priority, float i) StartPurpleColorText =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	local float red, green, blue;
	
	red = TranslateRange(#TXTCOL_MINPURPLE_RED, #TXTCOL_MAXPURPLE_RED, 0, 1, i, #TR_MODE_BOUNDVAL);
	green = TranslateRange(#TXTCOL_MINPURPLE_GREEN, #TXTCOL_MAXPURPLE_GREEN, 0, 1, i, #TR_MODE_BOUNDVAL);
	blue = TranslateRange(#TXTCOL_MINPURPLE_BLUE, #TXTCOL_MAXPURPLE_BLUE, 0, 1, i, #TR_MODE_BOUNDVAL);

	StartColoredTextFloat(client, priority, red, green, blue);
#endif
};

//========================================================================================================
// Gets a formatted string to start purple shade color, shades from reddish purple to blueish purple

string(float i) GetStartPurpleColorTextString =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return "";

	local float red, green, blue;
	local string result;
	
	red = TranslateRange(#TXTCOL_MINPURPLE_RED, #TXTCOL_MAXPURPLE_RED, 0, 1, i, #TR_MODE_BOUNDVAL);
	green = TranslateRange(#TXTCOL_MINPURPLE_GREEN, #TXTCOL_MAXPURPLE_GREEN, 0, 1, i, #TR_MODE_BOUNDVAL);
	blue = TranslateRange(#TXTCOL_MINPURPLE_BLUE, #TXTCOL_MAXPURPLE_BLUE, 0, 1, i, #TR_MODE_BOUNDVAL);

	result = GetColoredStartStringFloat(red, green, blue);

	return result;
#else
	return "";
#endif
};

//===========================================================================================================
// Custom gradients - With RGB Values encoded in 2 floats, in their 3 bytes, 0-15 values each one

void(entity client, float priority, float RGB_Min, float RGB_Max, float i) StartCustomColorShadeText =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return;

	local float redmin, greenmin, bluemin;
	local float redmax, greenmax, bluemax;

	local float red, green, blue;

	redmin = GetByte1(RGB_Min)/15;
	greenmin = GetByte2(RGB_Min)/15;
	bluemin = GetByte3(RGB_Min)/15;

	redmax = GetByte1(RGB_Max)/15;
	greenmax = GetByte2(RGB_Max)/15;
	bluemax = GetByte3(RGB_Max)/15;

	red = TranslateRange(redmin, redmax, 0, 1, i, #TR_MODE_BOUNDVAL);
	green = TranslateRange(greenmin, greenmax, 0, 1, i, #TR_MODE_BOUNDVAL);
	blue = TranslateRange(bluemin, bluemax, 0, 1, i, #TR_MODE_BOUNDVAL);

	StartColoredTextFloat(client, priority, red, green, blue);
#endif
};

string(float RGB_Min, float RGB_Max, float i) GetCustomColorShadeString =
{
#ifdef CLIENT_TEXTCOLORS
	if (!textcolors)
		return "";

	local string result;

	local float redmin, greenmin, bluemin;
	local float redmax, greenmax, bluemax;

	local float red, green, blue;

	redmin = GetByte1(RGB_Min)/15;
	greenmin = GetByte2(RGB_Min)/15;
	bluemin = GetByte3(RGB_Min)/15;

	redmax = GetByte1(RGB_Max)/15;
	greenmax = GetByte2(RGB_Max)/15;
	bluemax = GetByte3(RGB_Max)/15;

	red = TranslateRange(redmin, redmax, 0, 1, i, #TR_MODE_BOUNDVAL);
	green = TranslateRange(greenmin, greenmax, 0, 1, i, #TR_MODE_BOUNDVAL);
	blue = TranslateRange(bluemin, bluemax, 0, 1, i, #TR_MODE_BOUNDVAL);

	result = GetColoredStartStringFloat(red, green, blue);
	return result;
#else
	return "";
#endif
};
